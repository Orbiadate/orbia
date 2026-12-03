import type { ISqliteDatabase } from "./db";
import { lugaresMock, localesMock } from "../../data/lugares.mock";

const HORARIOS_POR_LOCAL: Record<string, { apertura: string; cierre: string }> = {
  "local-12": { apertura: "09:00", cierre: "20:00" },
  "local-14": { apertura: "10:00", cierre: "19:00" },
  "local-09": { apertura: "08:00", cierre: "22:00" },
  "local-10": { apertura: "09:00", cierre: "18:00" },
  "local-21": { apertura: "09:00", cierre: "20:00" },
  "local-22": { apertura: "08:00", cierre: "21:00" },
  "local-23": { apertura: "10:00", cierre: "20:00" },
  "local-31": { apertura: "10:00", cierre: "19:00" },
  "local-32": { apertura: "13:00", cierre: "23:00" },
  "local-33": { apertura: "08:00", cierre: "18:00" },
  n1: { apertura: "09:00", cierre: "20:00" },
};

/**
 * Inicializa las 5 tablas requeridas con llaves foráneas y siembra el catálogo base.
 * Ejecutarlo múltiples veces no duplica datos (INSERT OR IGNORE).
 * Nunca inserta citas de ejemplo: toda cuenta nueva inicia sin citas.
 */
export function inicializarEsquema(db: ISqliteDatabase): void {
  db.exec(`
    PRAGMA journal_mode = WAL;
    PRAGMA foreign_keys = ON;

    CREATE TABLE IF NOT EXISTS usuarios (
      id TEXT PRIMARY KEY,
      nombre TEXT NOT NULL,
      correo TEXT UNIQUE NOT NULL,
      hash TEXT NOT NULL,
      creadoEn TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS lugares (
      id TEXT PRIMARY KEY,
      nombre TEXT NOT NULL,
      subtitulo TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS locales (
      id TEXT PRIMARY KEY,
      lugarId TEXT NOT NULL REFERENCES lugares(id) ON DELETE CASCADE,
      nombre TEXT NOT NULL,
      tipo TEXT NOT NULL,
      numeroLocal TEXT NOT NULL,
      categoria TEXT NOT NULL,
      estado TEXT NOT NULL DEFAULT 'Abierto hoy',
      horaApertura TEXT NOT NULL DEFAULT '09:00',
      horaCierre TEXT NOT NULL DEFAULT '20:00'
    );

    CREATE TABLE IF NOT EXISTS servicios (
      id TEXT PRIMARY KEY,
      localId TEXT NOT NULL REFERENCES locales(id) ON DELETE CASCADE,
      nombre TEXT NOT NULL,
      duracion TEXT NOT NULL,
      duracionMinutos INTEGER NOT NULL,
      precio REAL NOT NULL DEFAULT 0
    );

    CREATE TABLE IF NOT EXISTS citas (
      id TEXT PRIMARY KEY,
      userId TEXT NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
      usuario TEXT NOT NULL,
      lugarId TEXT NOT NULL REFERENCES lugares(id),
      localId TEXT NOT NULL REFERENCES locales(id),
      negocioId TEXT NOT NULL,
      servicioId TEXT NOT NULL REFERENCES servicios(id),
      fecha TEXT NOT NULL,
      hora TEXT NOT NULL,
      duracionMinutos INTEGER NOT NULL DEFAULT 30,
      estado TEXT NOT NULL,
      creadaEn TEXT NOT NULL
    );

    CREATE INDEX IF NOT EXISTS idx_usuarios_correo ON usuarios(correo);
    CREATE INDEX IF NOT EXISTS idx_locales_lugarId ON locales(lugarId);
    CREATE INDEX IF NOT EXISTS idx_servicios_localId ON servicios(localId);
    CREATE INDEX IF NOT EXISTS idx_citas_userId ON citas(userId);
    CREATE INDEX IF NOT EXISTS idx_citas_local_fecha ON citas(localId, fecha, hora);
  `);

  sembrarCatalogoBase(db);
}

function sembrarCatalogoBase(db: ISqliteDatabase): void {
  const insLugar = db.prepare(`INSERT OR IGNORE INTO lugares (id, nombre, subtitulo) VALUES (?, ?, ?)`);
  for (const l of lugaresMock) {
    insLugar.run(l.id, l.nombre, l.subtitulo);
  }

  const insLocal = db.prepare(
    `INSERT OR IGNORE INTO locales (id, lugarId, nombre, tipo, numeroLocal, categoria, estado, horaApertura, horaCierre)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`
  );
  for (const loc of localesMock) {
    const h = HORARIOS_POR_LOCAL[loc.id] ?? { apertura: "09:00", cierre: "20:00" };
    insLocal.run(loc.id, loc.lugarId, loc.nombre, loc.tipo, loc.numeroLocal, loc.categoria, loc.estado || "Abierto hoy", h.apertura, h.cierre);
  }
  insLocal.run("n1", "plaza-central", "Salón Bella Vista", "Belleza", "01", "Belleza", "Abierto hoy", "09:00", "20:00");

  const insServ = db.prepare(
    `INSERT OR IGNORE INTO servicios (id, localId, nombre, duracion, duracionMinutos, precio) VALUES (?, ?, ?, ?, ?, ?)`
  );
  for (const loc of localesMock) {
    for (const s of loc.servicios || []) {
      insServ.run(s.id, loc.id, s.nombre, s.duracion, s.duracionMinutos, s.precio);
    }
  }
  insServ.run("s1", "n1", "Corte de cabello", "30 min", 30, 150);
}
