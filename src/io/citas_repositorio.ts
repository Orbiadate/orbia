import crypto from "node:crypto";
import type { Cita } from "../types";
import { db } from "./db";
import { validarReservaSlot, type ResultadoValidacionSlot } from "../tools/horarios_puros";

export interface CitaEnriquecida extends Cita {
  readonly lugarNombre?: string;
  readonly localNombre?: string;
  readonly servicioNombre?: string;
}

function mapearCita(row: Record<string, unknown>): CitaEnriquecida {
  return {
    id: String(row.id),
    userId: String(row.userId),
    usuario: String(row.usuario),
    lugarId: String(row.lugarId),
    localId: String(row.localId),
    negocioId: String(row.negocioId),
    servicioId: String(row.servicioId),
    fecha: String(row.fecha),
    hora: String(row.hora),
    duracionMinutos: Number(row.duracionMinutos ?? 30),
    estado: String(row.estado) as Cita["estado"],
    creadaEn: String(row.creadaEn),
    lugarNombre: row.lugarNombre ? String(row.lugarNombre) : String(row.lugarId),
    localNombre: row.localNombre ? String(row.localNombre) : String(row.localId),
    servicioNombre: row.servicioNombre ? String(row.servicioNombre) : String(row.servicioId),
  };
}

export function listarTodasCitas(): CitaEnriquecida[] {
  return db.prepare(`
    SELECT c.*, l.nombre AS lugarNombre, loc.nombre AS localNombre, s.nombre AS servicioNombre
    FROM citas c
    LEFT JOIN lugares l ON c.lugarId = l.id
    LEFT JOIN locales loc ON c.localId = loc.id
    LEFT JOIN servicios s ON c.servicioId = s.id
    ORDER BY c.fecha ASC, c.hora ASC
  `).all().map(mapearCita);
}

export function listarCitasPorUsuario(userId: string): CitaEnriquecida[] {
  return db.prepare(`
    SELECT c.*, l.nombre AS lugarNombre, loc.nombre AS localNombre, s.nombre AS servicioNombre
    FROM citas c
    LEFT JOIN lugares l ON c.lugarId = l.id
    LEFT JOIN locales loc ON c.localId = loc.id
    LEFT JOIN servicios s ON c.servicioId = s.id
    WHERE c.userId = ?
    ORDER BY c.fecha ASC, c.hora ASC
  `).all(userId).map(mapearCita);
}

export function listarCitasLocalFecha(localId: string, fecha: string): CitaEnriquecida[] {
  return db.prepare(`SELECT * FROM citas WHERE localId = ? AND fecha = ?`).all(localId, fecha).map(mapearCita);
}

export function insertarCita(cita: Cita): void {
  db.prepare(`
    INSERT INTO citas (id, userId, usuario, lugarId, localId, negocioId, servicioId, fecha, hora, duracionMinutos, estado, creadaEn)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  `).run(
    cita.id, cita.userId, cita.usuario, cita.lugarId, cita.localId, cita.negocioId,
    cita.servicioId, cita.fecha, cita.hora, cita.duracionMinutos ?? 30, cita.estado,
    cita.creadaEn ?? new Date().toISOString()
  );
}

export interface ParamsReservaAtomica {
  readonly userId: string;
  readonly usuario: string;
  readonly lugarId: string;
  readonly localId: string;
  readonly servicioId: string;
  readonly fecha: string;
  readonly hora: string;
  readonly duracionMinutos: number;
  readonly horaApertura: string;
  readonly horaCierre: string;
  readonly ahoraFecha: string;
  readonly ahoraHora: string;
}

export function reservarCitaAtomica(
  params: ParamsReservaAtomica
): { ok: true; cita: Cita } | { ok: false; codigo: 400 | 409; error: string } {
  db.exec(`BEGIN IMMEDIATE`);
  try {
    const existentes = listarCitasLocalFecha(params.localId, params.fecha);
    const validacion: ResultadoValidacionSlot = validarReservaSlot({
      fecha: params.fecha,
      hora: params.hora,
      duracionMinutos: params.duracionMinutos,
      horaApertura: params.horaApertura,
      horaCierre: params.horaCierre,
      citasLocalFecha: existentes,
      ahoraFecha: params.ahoraFecha,
      ahoraHora: params.ahoraHora,
    });
    if (!validacion.ok) {
      db.exec(`ROLLBACK`);
      return validacion;
    }
    const nueva: Cita = {
      id: `cita-${crypto.randomUUID().slice(0, 8)}`,
      userId: params.userId,
      usuario: params.usuario,
      lugarId: params.lugarId,
      localId: params.localId,
      negocioId: params.localId,
      servicioId: params.servicioId,
      fecha: params.fecha,
      hora: params.hora,
      duracionMinutos: params.duracionMinutos,
      estado: "confirmada",
      creadaEn: new Date().toISOString(),
    };
    insertarCita(nueva);
    db.exec(`COMMIT`);
    return { ok: true, cita: nueva };
  } catch (err) {
    db.exec(`ROLLBACK`);
    throw err;
  }
}

export function modificarCitaAtomica(
  citaId: string,
  params: ParamsReservaAtomica
): { ok: true } | { ok: false; codigo: 400 | 404 | 409; error: string } {
  db.exec(`BEGIN IMMEDIATE`);
  try {
    const propia = db.prepare(`SELECT id FROM citas WHERE id = ? AND userId = ?`).get(citaId, params.userId);
    if (!propia) {
      db.exec(`ROLLBACK`);
      return { ok: false, codigo: 404, error: "Cita no encontrada para este usuario" };
    }
    const existentes = listarCitasLocalFecha(params.localId, params.fecha).filter((c) => c.id !== citaId);
    const validacion = validarReservaSlot({
      fecha: params.fecha,
      hora: params.hora,
      duracionMinutos: params.duracionMinutos,
      horaApertura: params.horaApertura,
      horaCierre: params.horaCierre,
      citasLocalFecha: existentes,
      ahoraFecha: params.ahoraFecha,
      ahoraHora: params.ahoraHora,
    });
    if (!validacion.ok) {
      db.exec(`ROLLBACK`);
      return validacion;
    }
    db.prepare(`
      UPDATE citas SET lugarId = ?, localId = ?, negocioId = ?, servicioId = ?, fecha = ?, hora = ?, duracionMinutos = ?, estado = 'modificada'
      WHERE id = ? AND userId = ?
    `).run(params.lugarId, params.localId, params.localId, params.servicioId, params.fecha, params.hora, params.duracionMinutos, citaId, params.userId);
    db.exec(`COMMIT`);
    return { ok: true };
  } catch (err) {
    db.exec(`ROLLBACK`);
    throw err;
  }
}

export function actualizarEstadoCita(citaId: string, userId: string, estado: Cita["estado"]): void {
  db.prepare(`UPDATE citas SET estado = ? WHERE id = ? AND userId = ?`).run(estado, citaId, userId);
}

export function reemplazarCitas(citas: readonly Cita[]): void {
  db.exec(`DELETE FROM citas`);
  for (const c of citas) insertarCita(c);
}
