import path from "path";
import fs from "fs";
import type { Usuario } from "../tools/auth";
import { inicializarEsquema } from "./db_esquema";

export interface ISqliteStatement {
  run(...params: unknown[]): { changes: number | bigint; lastInsertRowid: number | bigint };
  get(...params: unknown[]): Record<string, unknown> | undefined;
  all(...params: unknown[]): Record<string, unknown>[];
}

export interface ISqliteDatabase {
  exec(sql: string): void;
  prepare(sql: string): ISqliteStatement;
  close(): void;
}

// eslint-disable-next-line @typescript-eslint/no-var-requires
const { DatabaseSync } = require("node:sqlite") as {
  DatabaseSync: new (location: string, options?: unknown) => ISqliteDatabase;
};

export const RUTA_DB =
  process.env.ORBIA_DB_PATH ||
  path.resolve(__dirname, "../../data/orbia.db");

const dirBase = path.dirname(RUTA_DB);
if (!fs.existsSync(dirBase)) {
  fs.mkdirSync(dirBase, { recursive: true });
}

export const db: ISqliteDatabase = new DatabaseSync(RUTA_DB);
inicializarEsquema(db);

function mapearUsuario(row: Record<string, unknown> | undefined): Usuario | null {
  if (!row) return null;
  return {
    id: String(row.id),
    nombre: String(row.nombre),
    correo: String(row.correo),
    hash: String(row.hash),
    creadoEn: String(row.creadoEn),
  };
}

export function insertarUsuario(usuario: Usuario): void {
  const stmt = db.prepare(`
    INSERT INTO usuarios (id, nombre, correo, hash, creadoEn)
    VALUES (?, ?, ?, ?, ?)
  `);
  stmt.run(
    usuario.id,
    usuario.nombre,
    usuario.correo.toLowerCase().trim(),
    usuario.hash,
    usuario.creadoEn
  );
}

export function buscarUsuarioPorCorreo(correo: string): Usuario | null {
  const stmt = db.prepare(`SELECT id, nombre, correo, hash, creadoEn FROM usuarios WHERE correo = ?`);
  return mapearUsuario(stmt.get(correo.toLowerCase().trim()));
}

export function buscarUsuarioPorId(id: string): Usuario | null {
  const stmt = db.prepare(`SELECT id, nombre, correo, hash, creadoEn FROM usuarios WHERE id = ?`);
  return mapearUsuario(stmt.get(id));
}

export function listarUsuarios(): Usuario[] {
  const stmt = db.prepare(`SELECT id, nombre, correo, hash, creadoEn FROM usuarios`);
  return stmt.all().map((row) => mapearUsuario(row)!);
}
