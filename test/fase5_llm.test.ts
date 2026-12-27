import test, { after, beforeEach } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import type { Server } from "node:http";
import { sanitizarMensajeSinPII, validarBorradorIA } from "../src/core/reserva_ia";
import type { ProveedorIA } from "../src/io/llm";

const tempDbPath = path.join(os.tmpdir(), `orbia-f5-${Date.now()}.db`);
const tempLogPath = path.join(os.tmpdir(), `orbia-tokens-${Date.now()}.log`);
process.env.ORBIA_DB_PATH = tempDbPath;
process.env.TOKENS_LOG_PATH = tempLogPath;

// eslint-disable-next-line @typescript-eslint/no-var-requires
const { app } = require("../src/io/server") as typeof import("../src/io/server");
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { db } = require("../src/io/db") as typeof import("../src/io/db");
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { configurarProveedorIA, interpretarReservaConIA } = require("../src/io/llm") as typeof import("../src/io/llm");
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { reiniciarContadoresIA } = require("../src/io/routes/tools.routes") as typeof import("../src/io/routes/tools.routes");

const LUGARES = [{ id: "terraza-san-fernando", nombre: "Terraza de San Fernando" }];
const LOCALES = [
  { id: "loc-tsf-1", lugarId: "terraza-san-fernando", nombre: "Cocina Central", horaApertura: "13:00", horaCierre: "22:00" },
  { id: "loc-tsf-2", lugarId: "terraza-san-fernando", nombre: "Café Jardín", horaApertura: "07:00", horaCierre: "21:00" },
];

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

beforeEach(() => reiniciarContadoresIA());

after(async () => {
  if (server) await new Promise<void>((resolve) => server.close(() => resolve()));
  db.close();
  for (const f of [tempDbPath, `${tempDbPath}-wal`, `${tempDbPath}-shm`, tempLogPath]) {
    if (fs.existsSync(f)) fs.unlinkSync(f);
  }
});

test("Núcleo puro: sanitiza PII, rechaza fechas/horas pasadas, IDs inventados y hora ambigua", () => {
  const limpio = sanitizarMensajeSinPII("Soy ana@mail.com tel 312-123-4567 quiero mesa");
  assert.equal(limpio.includes("ana@mail.com"), false);
  assert.equal(limpio.includes("312-123-4567"), false);

  // Fecha pasada + ID inventado -> se descartan
  const resPasada = validarBorradorIA({
    cruda: { lugarId: "inventado", localId: "loc-falso", personas: 6, fecha: "2020-01-01", hora: "20:00" },
    previo: {},
    mensajeUsuario: "mesa para 6 ayer",
    lugares: LUGARES,
    locales: LOCALES,
    ahoraFecha: "2026-12-26",
    ahoraHora: "18:00",
  });
  assert.equal(resPasada.borrador.lugarId, undefined);
  assert.equal(resPasada.borrador.fecha, undefined);
  assert.equal(resPasada.borrador.personas, 6);

  // Hora pasada hoy -> se descarta
  const resHoraPasada = validarBorradorIA({
    cruda: { lugarId: "terraza-san-fernando", localId: "loc-tsf-1", personas: 4, fecha: "2026-12-26", hora: "14:00" },
    previo: {},
    mensajeUsuario: "hoy a las 2pm",
    lugares: LUGARES,
    locales: LOCALES,
    ahoraFecha: "2026-12-26",
    ahoraHora: "18:00",
  });
  assert.equal(resHoraPasada.borrador.hora, undefined);
  assert.ok(resHoraPasada.faltantes.includes("hora"));

  // Hora ambigua ("a las 8") en local abierto 07:00-21:00 -> pregunta entre 08:00 y 20:00
  const resAmbigua = validarBorradorIA({
    cruda: { lugarId: "terraza-san-fernando", localId: "loc-tsf-2", personas: 4, fecha: "2026-12-27", hora: "08:00" },
    previo: {},
    mensajeUsuario: "mesa para 4 mañana a las 8",
    lugares: LUGARES,
    locales: LOCALES,
    ahoraFecha: "2026-12-26",
    ahoraHora: "18:00",
  });
  assert.equal(resAmbigua.listoParaCroquis, false);
  assert.deepEqual(resAmbigua.ambiguedad?.opciones, ["08:00", "20:00"]);
});

test("llm.ts con Gemini simulado: frase completa, dato faltante, JSON inválido, falla y log sin mensajes", async () => {
  let ultimoPromptEnviado = "";
  const mockOk: ProveedorIA = {
    async completar(_sys, user) {
      ultimoPromptEnviado = user;
      return {
        texto: JSON.stringify({
          lugarId: "terraza-san-fernando",
          localId: "loc-tsf-1",
          personas: 6,
          fecha: "2026-12-27",
          hora: "20:00",
        }),
        tokensUsados: 120,
      };
    },
  };

  const r1 = await interpretarReservaConIA({
    mensaje: "mesa para 6 mañana a las 8pm en la Terraza, mi correo es x@y.com",
    borradorPrevio: {},
    lugares: LUGARES,
    locales: LOCALES,
    conversacionId: "conv-1",
    ahora: new Date("2026-12-26T20:00:00-06:00"),
    proveedor: mockOk,
  });
  assert.equal(r1.ok, true);
  if (r1.ok) {
    assert.equal(r1.validacion.listoParaCroquis, true);
    assert.equal(r1.validacion.borrador.personas, 6);
    assert.equal(r1.tokensUsados, 120);
  }
  assert.equal(ultimoPromptEnviado.includes("x@y.com"), false);
  const logContenido = fs.readFileSync(tempLogPath, "utf-8");
  assert.equal(logContenido.includes("mesa para 6"), false);

  // JSON mal formado
  const mockMalo: ProveedorIA = { async completar() { return { texto: "no es json {{{", tokensUsados: 10 }; } };
  const rMalo = await interpretarReservaConIA({
    mensaje: "hola", borradorPrevio: {}, lugares: LUGARES, locales: LOCALES, conversacionId: "c", proveedor: mockMalo,
  });
  assert.equal(rMalo.ok, false);

  // Falla de la IA
  const mockFalla: ProveedorIA = { async completar() { throw new Error("Timeout"); } };
  const rFalla = await interpretarReservaConIA({
    mensaje: "hola", borradorPrevio: {}, lugares: LUGARES, locales: LOCALES, conversacionId: "c", proveedor: mockFalla,
  });
  assert.equal(rFalla.ok, false);
  if (!rFalla.ok) assert.equal(rFalla.error, "El asistente no está disponible, puedes reservar manualmente");
});

test("HTTP /api/tools/chat-reserva: exige JWT, ignora userId del body y aplica límite de 20 por usuario", async () => {
  await iniciarServidor();
  configurarProveedorIA({
    async completar() {
      return { texto: JSON.stringify({ personas: 4 }), tokensUsados: 50 };
    },
  });

  // Sin token -> 401
  const res401 = await fetch(`${baseUrl}/api/tools/chat-reserva`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ mensaje: "mesa para 4", userId: "atacante" }),
  });
  assert.equal(res401.status, 401);

  // Registrar usuario real
  const resReg = await fetch(`${baseUrl}/auth/registro`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      nombre: "Luis", correo: `luis-${Date.now()}@orbia.app`, contrasena: "Password123!", confirmacion: "Password123!",
    }),
  });
  const { token } = (await resReg.json()) as { token: string };

  // Fallo del proveedor NO descuenta del límite diario
  configurarProveedorIA({ async completar() { throw new Error("Error HTTP 404"); } });
  const resFallo = await fetch(`${baseUrl}/api/tools/chat-reserva`, {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${token}` },
    body: JSON.stringify({ mensaje: "hola" }),
  });
  assert.equal(resFallo.status, 502);
  const bodyFallo = (await resFallo.json()) as { error: string; mensajesRestantes: number };
  assert.equal(bodyFallo.error, "El asistente no está disponible, puedes reservar manualmente");
  assert.equal(bodyFallo.mensajesRestantes, 20);

  configurarProveedorIA({ async completar() { return { texto: JSON.stringify({ personas: 4 }), tokensUsados: 50 }; } });

  // 20 mensajes permitidos, el 21 retorna 429
  for (let i = 0; i < 20; i++) {
    const r = await fetch(`${baseUrl}/api/tools/chat-reserva`, {
      method: "POST",
      headers: { "Content-Type": "application/json", Authorization: `Bearer ${token}` },
      body: JSON.stringify({ mensaje: "mesa para 4" }),
    });
    assert.equal(r.status, 200);
  }
  const res21 = await fetch(`${baseUrl}/api/tools/chat-reserva`, {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${token}` },
    body: JSON.stringify({ mensaje: "mensaje 21" }),
  });
  assert.equal(res21.status, 429);
});
