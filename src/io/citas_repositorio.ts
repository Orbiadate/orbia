import type { Cita } from "../types";
import { db } from "./db";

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
  const stmt = db.prepare(`
    SELECT c.*, l.nombre AS lugarNombre, loc.nombre AS localNombre, s.nombre AS servicioNombre
    FROM citas c
    LEFT JOIN lugares l ON c.lugarId = l.id
    LEFT JOIN locales loc ON c.localId = loc.id
    LEFT JOIN servicios s ON c.servicioId = s.id
    ORDER BY c.fecha ASC, c.hora ASC
  `);
  return stmt.all().map(mapearCita);
}

export function listarCitasPorUsuario(userId: string): CitaEnriquecida[] {
  const stmt = db.prepare(`
    SELECT c.*, l.nombre AS lugarNombre, loc.nombre AS localNombre, s.nombre AS servicioNombre
    FROM citas c
    LEFT JOIN lugares l ON c.lugarId = l.id
    LEFT JOIN locales loc ON c.localId = loc.id
    LEFT JOIN servicios s ON c.servicioId = s.id
    WHERE c.userId = ?
    ORDER BY c.fecha ASC, c.hora ASC
  `);
  return stmt.all(userId).map(mapearCita);
}

export function insertarCita(cita: Cita): void {
  const stmt = db.prepare(`
    INSERT INTO citas (id, userId, usuario, lugarId, localId, negocioId, servicioId, fecha, hora, duracionMinutos, estado, creadaEn)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  `);
  stmt.run(
    cita.id,
    cita.userId,
    cita.usuario,
    cita.lugarId,
    cita.localId,
    cita.negocioId,
    cita.servicioId,
    cita.fecha,
    cita.hora,
    cita.duracionMinutos ?? 30,
    cita.estado,
    cita.creadaEn ?? new Date().toISOString()
  );
}

export function actualizarEstadoCita(citaId: string, userId: string, estado: Cita["estado"]): void {
  const stmt = db.prepare(`UPDATE citas SET estado = ? WHERE id = ? AND userId = ?`);
  stmt.run(estado, citaId, userId);
}

export function actualizarHorarioCita(cita: Cita): void {
  const stmt = db.prepare(`
    UPDATE citas
    SET lugarId = ?, localId = ?, negocioId = ?, servicioId = ?, fecha = ?, hora = ?, estado = ?
    WHERE id = ? AND userId = ?
  `);
  stmt.run(cita.lugarId, cita.localId, cita.negocioId, cita.servicioId, cita.fecha, cita.hora, cita.estado, cita.id, cita.userId);
}

export function reemplazarCitas(citas: readonly Cita[]): void {
  db.exec(`DELETE FROM citas`);
  for (const c of citas) {
    insertarCita(c);
  }
}
