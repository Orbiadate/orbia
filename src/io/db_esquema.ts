import type { ISqliteDatabase } from "./db";
import { lugaresMock, localesMock } from "../../data/lugares.mock";

/**
 * Inicializa las 5 tablas requeridas con llaves foráneas y siembra el catálogo base.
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
      estado TEXT NOT NULL DEFAULT 'Abierto hoy'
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
    `INSERT OR IGNORE INTO locales (id, lugarId, nombre, tipo, numeroLocal, categoria, estado) VALUES (?, ?, ?, ?, ?, ?, ?)`
  );
  for (const loc of localesMock) {
    insLocal.run(loc.id, loc.lugarId, loc.nombre, loc.tipo, loc.numeroLocal, loc.categoria, loc.estado || "Abierto hoy");
  }
  insLocal.run("n1", "plaza-central", "Salón Bella Vista", "Belleza", "01", "Belleza", "Abierto hoy");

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
