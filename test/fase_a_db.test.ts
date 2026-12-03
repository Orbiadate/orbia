import test, { after, beforeEach } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import type { Server } from "node:http";
import { horariosMock } from "../data/negocios.mock";

const tempDbPath = path.join(os.tmpdir(), `orbia-fase-a-${Date.now()}.db`);
process.env.ORBIA_DB_PATH = tempDbPath;

// eslint-disable-next-line @typescript-eslint/no-var-requires
const { app } = require("../src/io/server") as typeof import("../src/io/server");
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { db } = require("../src/io/db") as typeof import("../src/io/db");
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { actualizarEstadoCitas } = require("../src/io/routes/citas.routes") as typeof import("../src/io/routes/citas.routes");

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

beforeEach(() => {
  actualizarEstadoCitas([]);
});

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

test("Fase A SQLite: tablas existen y catálogo no inserta citas de ejemplo", () => {
  const tablas = db
    .prepare(`SELECT name FROM sqlite_master WHERE type='table'`)
    .all()
    .map((r) => String(r.name));

  for (const esperada of ["usuarios", "lugares", "locales", "servicios", "citas"]) {
    assert.ok(tablas.includes(esperada), `Falta tabla ${esperada}`);
  }
  const conteoCitas = db.prepare(`SELECT COUNT(*) AS total FROM citas`).get();
  assert.equal(Number(conteoCitas?.total), 0);
});

test("Fase A HTTP + SQLite: registro, correo duplicado, contraseña incorrecta, sin token, cuenta nueva y aislamiento", async () => {
  await iniciarServidor();
  const correoA = `ana-${Date.now()}@orbia.app`;
  const correoB = `beto-${Date.now()}@orbia.app`;

  // 1. Registro exitoso
  const resRegA = await fetch(`${baseUrl}/auth/registro`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ nombre: "Ana", correo: correoA, contrasena: "Password123!", confirmacion: "Password123!" }),
  });
  const dataRegA = (await resRegA.json()) as { ok: boolean; token: string; usuario: { id: string } };
  assert.equal(resRegA.status, 201);
  assert.equal(dataRegA.ok, true);
  assert.ok(dataRegA.token.length > 20);

  // Verificar que la contraseña se guardó hasheada (nunca en texto plano)
  const filaA = db.prepare(`SELECT hash FROM usuarios WHERE id = ?`).get(dataRegA.usuario.id);
  assert.ok(String(filaA?.hash).startsWith("$2"));

  // 2. Correo duplicado -> 409
  const resDup = await fetch(`${baseUrl}/auth/registro`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ nombre: "Ana2", correo: correoA, contrasena: "Password123!", confirmacion: "Password123!" }),
  });
  assert.equal(resDup.status, 409);

  // 3. Contraseña incorrecta -> 401
  const resBadPass = await fetch(`${baseUrl}/auth/login`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ correo: correoA, contrasena: "Incorrecta999" }),
  });
  assert.equal(resBadPass.status, 401);

  // 4. Acceso sin token -> 401
  const resSinToken = await fetch(`${baseUrl}/api/citas`);
  assert.equal(resSinToken.status, 401);

  // 5. Cuenta nueva sin citas
  const resCitasA0 = await fetch(`${baseUrl}/api/citas`, {
    headers: { Authorization: `Bearer ${dataRegA.token}` },
  });
  const dataCitasA0 = (await resCitasA0.json()) as { citas: unknown[] };
  assert.equal(resCitasA0.status, 200);
  assert.equal(dataCitasA0.citas.length, 0);

  // 6. Usuario A crea cita (enviando un userId falso en el body; debe ignorarlo y usar el del token)
  const resCrearA = await fetch(`${baseUrl}/api/citas`, {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${dataRegA.token}` },
    body: JSON.stringify({ userId: "usr-falso", horario: horariosMock[0] }),
  });
  const dataCrearA = (await resCrearA.json()) as { cita: { userId: string } };
  assert.equal(resCrearA.status, 201);
  assert.equal(dataCrearA.cita.userId, dataRegA.usuario.id);

  // Usuario B no puede ver las citas de A
  const resRegB = await fetch(`${baseUrl}/auth/registro`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ nombre: "Beto", correo: correoB, contrasena: "Password123!", confirmacion: "Password123!" }),
  });
  const dataRegB = (await resRegB.json()) as { token: string };
  const resCitasB = await fetch(`${baseUrl}/api/citas`, {
    headers: { Authorization: `Bearer ${dataRegB.token}` },
  });
  const dataCitasB = (await resCitasB.json()) as { citas: unknown[] };
  assert.equal(resCitasB.status, 200);
  assert.equal(dataCitasB.citas.length, 0);
});
