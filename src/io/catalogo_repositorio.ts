import { db } from "./db";
import type { LocalMock, LugarMock } from "../../data/lugares.mock";

export interface LocalDb extends LocalMock {
  horaApertura: string;
  horaCierre: string;
}

export interface ServicioDb {
  id: string;
  localId: string;
  localNombre: string;
  lugarId: string;
  lugarNombre: string;
  categoria: string;
  nombre: string;
  duracion: string;
  duracionMinutos: number;
  precio: number;
}

export function listarLugaresDb(): LugarMock[] {
  const rows = db.prepare(`SELECT id, nombre, subtitulo FROM lugares ORDER BY nombre ASC`).all();
  return rows.map((r) => ({
    id: String(r.id),
    nombre: String(r.nombre),
    subtitulo: String(r.subtitulo),
    localesIds: [],
  }));
}

export function buscarLugarDb(id: string): LugarMock | null {
  const row = db.prepare(`SELECT id, nombre, subtitulo FROM lugares WHERE id = ?`).get(id);
  if (!row) return null;
  return { id: String(row.id), nombre: String(row.nombre), subtitulo: String(row.subtitulo), localesIds: [] };
}

export function listarLocalesDb(): LocalDb[] {
  const rows = db
    .prepare(`SELECT id, lugarId, nombre, tipo, numeroLocal, categoria, estado, horaApertura, horaCierre FROM locales`)
    .all();
  return rows.map((r) => ({
    id: String(r.id),
    lugarId: String(r.lugarId),
    nombre: String(r.nombre),
    tipo: String(r.tipo),
    numeroLocal: String(r.numeroLocal),
    categoria: String(r.categoria) as LocalMock["categoria"],
    estado: String(r.estado),
    horaApertura: String(r.horaApertura),
    horaCierre: String(r.horaCierre),
  }));
}

export function buscarLocalDb(id: string): LocalDb | null {
  const row = db
    .prepare(`SELECT id, lugarId, nombre, tipo, numeroLocal, categoria, estado, horaApertura, horaCierre FROM locales WHERE id = ?`)
    .get(id);
  if (!row) return null;
  const servicios = db
    .prepare(`SELECT id, nombre, duracion, duracionMinutos, precio FROM servicios WHERE localId = ?`)
    .all(id)
    .map((s) => ({
      id: String(s.id),
      nombre: String(s.nombre),
      duracion: String(s.duracion),
      duracionMinutos: Number(s.duracionMinutos),
      precio: Number(s.precio),
    }));
  return {
    id: String(row.id),
    lugarId: String(row.lugarId),
    nombre: String(row.nombre),
    tipo: String(row.tipo),
    numeroLocal: String(row.numeroLocal),
    categoria: String(row.categoria) as LocalMock["categoria"],
    estado: String(row.estado),
    horaApertura: String(row.horaApertura),
    horaCierre: String(row.horaCierre),
    servicios,
  };
}

export function listarServiciosDb(): ServicioDb[] {
  const rows = db
    .prepare(`
      SELECT s.id, s.localId, s.nombre, s.duracion, s.duracionMinutos, s.precio,
             loc.nombre AS localNombre, loc.lugarId, loc.categoria, l.nombre AS lugarNombre
      FROM servicios s
      JOIN locales loc ON s.localId = loc.id
      JOIN lugares l ON loc.lugarId = l.id
    `)
    .all();
  return rows.map((r) => ({
    id: String(r.id),
    localId: String(r.localId),
    localNombre: String(r.localNombre),
    lugarId: String(r.lugarId),
    lugarNombre: String(r.lugarNombre),
    categoria: String(r.categoria),
    nombre: String(r.nombre),
    duracion: String(r.duracion),
    duracionMinutos: Number(r.duracionMinutos),
    precio: Number(r.precio),
  }));
}

export function buscarServicioEnLocalDb(servicioId: string, localId: string): ServicioDb | null {
  const row = db
    .prepare(`
      SELECT s.id, s.localId, s.nombre, s.duracion, s.duracionMinutos, s.precio,
             loc.nombre AS localNombre, loc.lugarId, loc.categoria, l.nombre AS lugarNombre
      FROM servicios s
      JOIN locales loc ON s.localId = loc.id
      JOIN lugares l ON loc.lugarId = l.id
      WHERE s.id = ? AND s.localId = ?
    `)
    .get(servicioId, localId);
  if (!row) return null;
  return {
    id: String(row.id),
    localId: String(row.localId),
    localNombre: String(row.localNombre),
    lugarId: String(row.lugarId),
    lugarNombre: String(row.lugarNombre),
    categoria: String(row.categoria),
    nombre: String(row.nombre),
    duracion: String(row.duracion),
    duracionMinutos: Number(row.duracionMinutos),
    precio: Number(row.precio),
  };
}
