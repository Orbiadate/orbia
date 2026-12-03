import test, { after, beforeEach } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import type { Server } from "node:http";
import type { Horario } from "../src/types";
import {
  reservarCita,
  cancelarCita,
  modificarCita,
  consultarCitasPorUserId,
  migrarYLimpiarCitas,
} from "../src/tools/acciones";
import { filtrarDisponibilidad } from "../src/tools/disponibilidad";
import { horariosMock, negociosMock } from "../data/negocios.mock";

const tempDbPath = path.join(os.tmpdir(), `orbia-test-citas-${Date.now()}.db`);
process.env.ORBIA_DB_PATH = tempDbPath;

// Importar servidor después de fijar USUARIOS_JSON_PATH para aislar data/usuarios.json
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { app } = require("../src/io/server") as typeof import("../src/io/server");
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { db } = require("../src/io/db") as typeof import("../src/io/db");
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { actualizarEstadoCitas } = require("../src/io/routes/citas.routes") as typeof import("../src/io/routes/citas.routes");

let server: Server;
let baseUrl = "";

async function iniciarServidorPrueba(): Promise<void> {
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

async function registrarUsuario(nombre: string, correo: string): Promise<{ token: string; id: string }> {
  const res = await fetch(`${baseUrl}/auth/registro`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      nombre,
      correo,
      contrasena: "Password123!",
      confirmacion: "Password123!",
    }),
  });
  const data = (await res.json()) as { ok: boolean; token: string; usuario: { id: string } };
  assert.equal(res.status, 201);
  assert.equal(data.ok, true);
  return { token: data.token, id: data.usuario.id };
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

test("Núcleo puro: migrarYLimpiarCitas elimina citas viejas sin userId", () => {
  const sucias = [
    { id: "cita-vieja", usuario: "carlos", negocioId: "n1", servicioId: "s1", fecha: "2026-09-11", hora: "10:00", estado: "confirmada" as const },
    { id: "cita-valida", userId: "usr-1", usuario: "Ana", negocioId: "n1", servicioId: "s1", fecha: "2026-09-11", hora: "16:30", estado: "confirmada" as const },
  ];
  const limpias = migrarYLimpiarCitas(sucias);
  assert.equal(limpias.length, 1);
  assert.equal(limpias[0].id, "cita-valida");
  assert.equal(limpias[0].lugarId, "plaza-central");
  assert.equal(limpias[0].localId, "n1");
});

test("Núcleo puro: usuario A no ve, modifica ni cancela citas de usuario B; disponibilidad excluye ocupado", () => {
  const slot: Horario = horariosMock[0];
  const citasIniciales: never[] = [];
  const trasA = reservarCita(citasIniciales, "Ana", slot, { userId: "usr-a", lugarId: "plaza-central", localId: "n1" });

  assert.equal(citasIniciales.length, 0);
  assert.equal(trasA[0].userId, "usr-a");
  assert.equal(trasA[0].lugarId, "plaza-central");
  assert.equal(trasA[0].localId, "n1");

  assert.equal(consultarCitasPorUserId(trasA, "usr-b").length, 0);

  const intentoCancelarB = cancelarCita(trasA, trasA[0].id, "usr-b");
  assert.equal(intentoCancelarB[0].estado, "confirmada");

  const intentoModificarB = modificarCita(trasA, trasA[0].id, horariosMock[1], "usr-b");
  assert.equal(intentoModificarB[0].hora, slot.hora);

  const disponiblesParaB = filtrarDisponibilidad(horariosMock, negociosMock, {
    nombreUsuario: "Beto",
    intencion: "agendar",
    servicio: "corte",
    franjaHora: "sin_especificar",
    franjaFecha: "sin_especificar",
    fechaPreferida: "2026-09-11",
    horaPreferida: "sin_especificar",
  }, trasA);

  assert.equal(disponiblesParaB.some((h) => h.negocioId === slot.negocioId && h.fecha === slot.fecha && h.hora === slot.hora), false);
});

test("HTTP: cuenta nueva sin citas, aislamiento entre A y B, y bloqueo de horario ocupado", async () => {
  await iniciarServidorPrueba();
  const userA = await registrarUsuario("Ana", `ana-${Date.now()}@orbia.app`);
  const userB = await registrarUsuario("Beto", `beto-${Date.now()}@orbia.app`);

  // Cuenta nueva inicia con 0 citas
  const resInicialB = await fetch(`${baseUrl}/api/citas`, {
    headers: { Authorization: `Bearer ${userB.token}` },
  });
  const dataInicialB = (await resInicialB.json()) as { ok: boolean; citas: unknown[] };
  assert.equal(resInicialB.status, 200);
  assert.equal(dataInicialB.citas.length, 0);

  // Usuario A reserva el primer horario futuro disponible de local-12 (2026-12-10 10:00)
  const slotA = horariosMock[2];
  const resReservaA = await fetch(`${baseUrl}/api/citas`, {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${userA.token}` },
    body: JSON.stringify({ horario: slotA, lugarId: "plaza-central", localId: slotA.negocioId }),
  });
  const dataReservaA = (await resReservaA.json()) as { ok: boolean; cita: { id: string; userId: string; lugarId: string; localId: string } };
  assert.equal(resReservaA.status, 201);
  assert.equal(dataReservaA.cita.userId, userA.id);
  assert.equal(dataReservaA.cita.lugarId, "plaza-central");
  assert.equal(dataReservaA.cita.localId, slotA.negocioId);

  // Usuario B sigue viendo 0 citas y no puede cancelar la cita de A
  const resCitasB = await fetch(`${baseUrl}/api/citas`, {
    headers: { Authorization: `Bearer ${userB.token}` },
  });
  const dataCitasB = (await resCitasB.json()) as { citas: unknown[] };
  assert.equal(dataCitasB.citas.length, 0);

  const resCancelarB = await fetch(`${baseUrl}/api/citas/${dataReservaA.cita.id}/cancelar`, {
    method: "POST",
    headers: { Authorization: `Bearer ${userB.token}` },
  });
  assert.equal(resCancelarB.status, 404);

  // Disponibilidad para B excluye el horario ocupado por A y no expone quién lo ocupó
  const resDispB = await fetch(`${baseUrl}/api/tools/disponibilidad?negocioId=${slotA.negocioId}&servicio=corte`);
  const dataDispB = (await resDispB.json()) as { horarios: Horario[] };
  assert.equal(dataDispB.horarios.some((h) => h.fecha === slotA.fecha && h.hora === slotA.hora), false);
  assert.equal(JSON.stringify(dataDispB).includes(userA.id), false);

  // Usuario B no puede reservar el horario ya ocupado por A
  const resChoqueB = await fetch(`${baseUrl}/api/citas`, {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${userB.token}` },
    body: JSON.stringify({ horario: slotA }),
  });
  assert.equal(resChoqueB.status, 409);
});
