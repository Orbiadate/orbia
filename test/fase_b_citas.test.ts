import test, { after, beforeEach } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import type { Server } from "node:http";
import { calcularHorariosLibres, validarReservaSlot } from "../src/tools/horarios_puros";

const tempDbPath = path.join(os.tmpdir(), `orbia-fase-b-${Date.now()}.db`);
process.env.ORBIA_DB_PATH = tempDbPath;

// eslint-disable-next-line @typescript-eslint/no-var-requires
const { app } = require("../src/io/server") as typeof import("../src/io/server");
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { db } = require("../src/io/db") as typeof import("../src/io/db");
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { inicializarEsquema } = require("../src/io/db_esquema") as typeof import("../src/io/db_esquema");
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { actualizarEstadoCitas } = require("../src/io/routes/citas.routes") as typeof import("../src/io/routes/citas.routes");

let server: Server;
let baseUrl = "";

async function iniciarServidor(): Promise<void> {
  if (server) return;
  await new Promise<void>((resolve) => {
    server = app.listen(0, "127.0.0.1", () => {
      const addr = server.address();
      if (addr && typeof addr === "object") baseUrl = `http://127.0.0.1:${addr.port}`;
      resolve();
    });
  });
}

async function registrar(nombre: string, correo: string): Promise<string> {
  const res = await fetch(`${baseUrl}/auth/registro`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ nombre, correo, contrasena: "Password123!", confirmacion: "Password123!" }),
  });
  const data = (await res.json()) as { token: string };
  assert.equal(res.status, 201);
  return data.token;
}

beforeEach(() => actualizarEstadoCitas([]));

after(async () => {
  if (server) await new Promise<void>((resolve) => server.close(() => resolve()));
  db.close();
  for (const ext of ["", "-wal", "-shm"]) {
    const f = `${tempDbPath}${ext}`;
    if (fs.existsSync(f)) fs.unlinkSync(f);
  }
});

test("Fase B pureza: cálculo de horarios libres según duración, horario del local, empalmes y cancelación", () => {
  const libres = calcularHorariosLibres({
    fecha: "2027-05-10",
    horaApertura: "09:00",
    horaCierre: "11:00",
    duracionMinutos: 45,
    citasLocalFecha: [{ hora: "09:30", duracionMinutos: 45, estado: "confirmada" }],
    ahoraFecha: "2026-12-03",
    ahoraHora: "10:00",
  });
  // 09:00 (09:00-09:45) choca con 09:30; 09:30 y 10:00 (10:00-10:45) chocan con 09:30-10:15; 10:30 (10:30-11:15) excede cierre 11:00
  assert.deepEqual(libres, []);

  // Si la cita se cancela, los horarios se liberan
  const trasCancelar = calcularHorariosLibres({
    fecha: "2027-05-10",
    horaApertura: "09:00",
    horaCierre: "11:00",
    duracionMinutos: 45,
    citasLocalFecha: [{ hora: "09:30", duracionMinutos: 45, estado: "cancelada" }],
    ahoraFecha: "2026-12-03",
    ahoraHora: "10:00",
  });
  assert.deepEqual(trasCancelar, ["09:00", "09:30", "10:00"]);

  const pasada = validarReservaSlot({
    fecha: "2020-01-01",
    hora: "10:00",
    duracionMinutos: 30,
    horaApertura: "09:00",
    horaCierre: "20:00",
    citasLocalFecha: [],
    ahoraFecha: "2026-12-03",
    ahoraHora: "10:00",
  });
  assert.equal(pasada.ok, false);
  if (!pasada.ok) assert.equal(pasada.codigo, 400);
});

test("Fase B SQLite idempotencia: ejecutar seed dos veces no duplica lugares, locales ni servicios", () => {
  const antes = Number(db.prepare(`SELECT COUNT(*) AS c FROM lugares`).get()?.c);
  inicializarEsquema(db);
  const despues = Number(db.prepare(`SELECT COUNT(*) AS c FROM lugares`).get()?.c);
  assert.ok(antes >= 3);
  assert.equal(antes, despues);
});

test("Fase B HTTP: catálogo, validación de fecha pasada/fuera de horario, empalmes, concurrencia, reprogramar y cancelar", async () => {
  await iniciarServidor();
  const tokenA = await registrar("Ana", `ana-b-${Date.now()}@orbia.app`);
  const tokenB = await registrar("Beto", `beto-b-${Date.now()}@orbia.app`);

  // Listar lugares, locales y servicios
  const resLug = await fetch(`${baseUrl}/api/lugares`);
  const dataLug = (await resLug.json()) as { lugares: unknown[] };
  assert.ok(dataLug.lugares.length >= 3);

  // Rechazar fecha pasada (400) y fuera de horario (400)
  const resPasada = await fetch(`${baseUrl}/api/citas`, {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${tokenA}` },
    body: JSON.stringify({ localId: "local-12", servicioId: "s1", fecha: "2020-01-01", hora: "10:00" }),
  });
  assert.equal(resPasada.status, 400);

  const resFuera = await fetch(`${baseUrl}/api/citas`, {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${tokenA}` },
    body: JSON.stringify({ localId: "local-12", servicioId: "s1", fecha: "2027-06-15", hora: "22:00" }),
  });
  assert.equal(resFuera.status, 400);

  // Concurrencia: A y B piden el mismo horario a la vez -> solo uno obtiene 201, el otro 409
  const [rA, rB] = await Promise.all([
    fetch(`${baseUrl}/api/citas`, {
      method: "POST",
      headers: { "Content-Type": "application/json", Authorization: `Bearer ${tokenA}` },
      body: JSON.stringify({ localId: "local-12", servicioId: "s2", fecha: "2027-06-15", hora: "10:00" }),
    }),
    fetch(`${baseUrl}/api/citas`, {
      method: "POST",
      headers: { "Content-Type": "application/json", Authorization: `Bearer ${tokenB}` },
      body: JSON.stringify({ localId: "local-12", servicioId: "s1", fecha: "2027-06-15", hora: "10:00" }),
    }),
  ]);
  const statuses = [rA.status, rB.status].sort();
  assert.deepEqual(statuses, [201, 409]);
  const ganadorToken = rA.status === 201 ? tokenA : tokenB;
  const perdedorToken = rA.status === 201 ? tokenB : tokenA;
  const ganadorBody = (await (rA.status === 201 ? rA : rB).json()) as { cita: { id: string } };

  // Empalme por duración (s2 dura 45 min: 10:00-10:45 -> 10:30 debe dar 409)
  const resEmpalme = await fetch(`${baseUrl}/api/citas`, {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${perdedorToken}` },
    body: JSON.stringify({ localId: "local-12", servicioId: "s1", fecha: "2027-06-15", hora: "10:30" }),
  });
  assert.equal(resEmpalme.status, 409);

  // Disponibilidad refleja el horario ocupado (10:00 y 10:30 ausentes)
  const resDisp = await fetch(`${baseUrl}/api/disponibilidad?localId=local-12&servicioId=s1&fecha=2027-06-15`);
  const dataDisp = (await resDisp.json()) as { horarios: string[] };
  assert.equal(dataDisp.horarios.includes("10:00"), false);
  assert.equal(dataDisp.horarios.includes("10:30"), false);

  // Ganador reprograma a 12:00 (200) y luego cancela (200), liberando 12:00
  const resMod = await fetch(`${baseUrl}/api/citas/${ganadorBody.cita.id}/modificar`, {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${ganadorToken}` },
    body: JSON.stringify({ fecha: "2027-06-15", hora: "12:00" }),
  });
  assert.equal(resMod.status, 200);

  const resCanc = await fetch(`${baseUrl}/api/citas/${ganadorBody.cita.id}/cancelar`, {
    method: "POST",
    headers: { Authorization: `Bearer ${ganadorToken}` },
  });
  assert.equal(resCanc.status, 200);

  // Tras cancelar, el perdedor puede reservar 12:00 (201)
  const resLibre = await fetch(`${baseUrl}/api/citas`, {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${perdedorToken}` },
    body: JSON.stringify({ localId: "local-12", servicioId: "s1", fecha: "2027-06-15", hora: "12:00" }),
  });
  assert.equal(resLibre.status, 201);
});
