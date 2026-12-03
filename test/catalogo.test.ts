import test, { after } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import type { Server } from "node:http";
import { lugaresMock, localesMock } from "../data/lugares.mock";
import { horariosMock, negociosMock } from "../data/negocios.mock";
import {
  filtrarLocalesPorLugar,
  obtenerCategoriasDeLugar,
  filtrarLocalesPorLugarYCategoria,
  resolverLugarEnMensaje,
} from "../src/tools/catalogo";
import { filtrarDisponibilidad } from "../src/tools/disponibilidad";

const tempDbPath = path.join(os.tmpdir(), `orbia-cat-${Date.now()}.db`);
process.env.ORBIA_DB_PATH = tempDbPath;

// eslint-disable-next-line @typescript-eslint/no-var-requires
const { app } = require("../src/io/server") as typeof import("../src/io/server");
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { db } = require("../src/io/db") as typeof import("../src/io/db");

let server: Server;
let baseUrl = "";

async function iniciarServidor(): Promise<void> {
  if (server) return;
  await new Promise<void>((resolve) => {
    server = app.listen(0, "127.0.0.1", () => {
      const addr = server.address();
      if (addr && typeof addr === "object") {
        baseUrl = `http://127.0.0.1:${addr.port}`;
      }
      resolve();
    });
  });
}

after(async () => {
  if (server) {
    await new Promise<void>((resolve) => server.close(() => resolve()));
  }
  db.close();
  for (const ext of ["", "-wal", "-shm"]) {
    const f = `${tempDbPath}${ext}`;
    if (fs.existsSync(f)) fs.unlinkSync(f);
  }
});

test("Catálogo puro: existen al menos 3 lugares y cada uno filtra solo sus locales y categorías", () => {
  assert.ok(lugaresMock.length >= 3);

  const localesCentral = filtrarLocalesPorLugar(localesMock, "plaza-central");
  const localesNorte = filtrarLocalesPorLugar(localesMock, "plaza-norte");
  const localesSur = filtrarLocalesPorLugar(localesMock, "galeria-sur");

  assert.ok(localesCentral.every((l) => l.lugarId === "plaza-central"));
  assert.ok(localesNorte.every((l) => l.lugarId === "plaza-norte"));
  assert.ok(localesSur.every((l) => l.lugarId === "galeria-sur"));

  const catsNorte = obtenerCategoriasDeLugar(localesMock, "plaza-norte");
  assert.deepEqual(catsNorte, ["Barbería", "Comida", "Belleza"]);

  const comidaSur = filtrarLocalesPorLugarYCategoria(localesMock, "galeria-sur", "Comida");
  assert.equal(comidaSur.length, 1);
  assert.equal(comidaSur[0].id, "local-32");
});

test("Resolución de lugar en chat: prioriza lugar mencionado, respeta seleccionado y pregunta si es ambiguo", () => {
  const otroLugar = resolverLugarEnMensaje("Quiero un corte en Plaza Norte", lugaresMock, "plaza-central");
  assert.equal(otroLugar.tipo, "exacto");
  if (otroLugar.tipo === "exacto") {
    assert.equal(otroLugar.lugarId, "plaza-norte");
  }

  const seleccionado = resolverLugarEnMensaje("Quiero un masaje mañana", lugaresMock, "plaza-norte");
  assert.equal(seleccionado.tipo, "seleccionado");
  if (seleccionado.tipo === "seleccionado") {
    assert.equal(seleccionado.lugarId, "plaza-norte");
  }

  const ambiguo = resolverLugarEnMensaje("Quiero ir a la plaza", lugaresMock, "plaza-central");
  assert.equal(ambiguo.tipo, "ambiguo");
  if (ambiguo.tipo === "ambiguo") {
    assert.ok(ambiguo.candidatos.length >= 2);
  }
});

test("Disponibilidad pura: respeta lugarId seleccionado", () => {
  const slotsNorte = filtrarDisponibilidad(horariosMock, negociosMock, {
    nombreUsuario: "Ana",
    intencion: "agendar",
    servicio: "corte",
    franjaHora: "sin_especificar",
    franjaFecha: "sin_especificar",
    fechaPreferida: "2026-12-10",
    horaPreferida: "10:00",
    lugarId: "plaza-norte",
  });
  assert.ok(slotsNorte.length > 0);
  assert.ok(slotsNorte.every((s) => s.lugarId === "plaza-norte"));
});

test("HTTP: endpoints /api/lugares/:id, /api/tools/parse (ambiguo y exacto) y /api/tools/disponibilidad por lugar", async () => {
  await iniciarServidor();

  const resLugar = await fetch(`${baseUrl}/api/lugares/galeria-sur?categoria=Servicios`);
  const dataLugar = (await resLugar.json()) as { ok: boolean; categorias: string[]; locales: { id: string }[] };
  assert.equal(resLugar.status, 200);
  assert.deepEqual(dataLugar.categorias, ["Belleza", "Comida", "Servicios"]);
  assert.equal(dataLugar.locales.length, 1);
  assert.equal(dataLugar.locales[0].id, "local-33");

  const resAmbiguo = await fetch(`${baseUrl}/api/tools/parse`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ mensaje: "Quiero ir a la plaza", lugarId: "plaza-central" }),
  });
  const dataAmbiguo = (await resAmbiguo.json()) as { necesitaAclaracion: boolean; pregunta: string };
  assert.equal(dataAmbiguo.necesitaAclaracion, true);
  assert.ok(dataAmbiguo.pregunta.length > 0);

  const resOtro = await fetch(`${baseUrl}/api/tools/parse`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ mensaje: "Corte en Galería Sur", lugarId: "plaza-central" }),
  });
  const dataOtro = (await resOtro.json()) as { necesitaAclaracion: boolean; data: { solicitud: { lugarId: string } } };
  assert.equal(dataOtro.necesitaAclaracion, false);
  assert.equal(dataOtro.data.solicitud.lugarId, "galeria-sur");
});
