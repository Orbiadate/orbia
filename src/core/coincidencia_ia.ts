import type { CatalogoLocalMinimo, CatalogoLugarMinimo } from "./reserva_ia";

const STOPWORDS = new Set([
  "en", "la", "el", "los", "las", "de", "del", "para", "mesa", "a", "al",
  "con", "por", "hoy", "manana", "personas", "persona", "am", "pm", "hrs",
]);

export function normalizarTextoIA(texto: string): string {
  return texto
    .toLowerCase()
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .replace(/[^a-z0-9\s]/g, " ")
    .replace(/\s+/g, " ")
    .trim();
}

export function extraerTerminosBusquedaIA(texto: string): string[] {
  return normalizarTextoIA(texto)
    .split(" ")
    .filter((t) => t.length >= 3 && !STOPWORDS.has(t) && !/^\d+$/.test(t));
}

function coincideNombre(nombreItem: string, textoUsuario: string): boolean {
  const normItem = normalizarTextoIA(nombreItem);
  const sinEspItem = normItem.replace(/\s+/g, "");
  const normUser = normalizarTextoIA(textoUsuario);
  const sinEspUser = normUser.replace(/\s+/g, "");
  if (!normUser) return false;
  if (normItem === normUser || sinEspItem === sinEspUser) return true;
  if (normItem.includes(normUser) || sinEspItem.includes(sinEspUser)) return true;

  const terminos = extraerTerminosBusquedaIA(textoUsuario);
  if (terminos.length === 0) return false;
  const unido = terminos.join("");
  if (unido.length >= 5 && sinEspItem.includes(unido)) return true;
  return terminos.every((t) => normItem.includes(t) || sinEspItem.includes(t));
}

export function buscarLugaresPorTexto(
  texto: string,
  lugares: readonly CatalogoLugarMinimo[],
): CatalogoLugarMinimo[] {
  return lugares.filter((l) => coincideNombre(l.nombre, texto));
}

export function buscarLocalesPorTexto(
  texto: string,
  locales: readonly CatalogoLocalMinimo[],
  lugarId?: string,
): CatalogoLocalMinimo[] {
  const pool = lugarId ? locales.filter((l) => l.lugarId === lugarId) : locales;
  return pool.filter((l) => coincideNombre(l.nombre, texto));
}

export function resolverCoincidenciaLugarYLocal(params: {
  readonly mensaje: string;
  readonly lugarActualId?: string;
  readonly lugares: readonly CatalogoLugarMinimo[];
  readonly locales: readonly CatalogoLocalMinimo[];
}): {
  readonly lugarId?: string;
  readonly localId?: string;
  readonly opcionesLocal: readonly CatalogoLocalMinimo[];
} {
  const { mensaje, lugarActualId, lugares, locales } = params;
  const normMsg = normalizarTextoIA(mensaje);
  const exactoLocal = locales.find((l) => normalizarTextoIA(l.nombre) === normMsg);
  if (exactoLocal) {
    return { lugarId: exactoLocal.lugarId, localId: exactoLocal.id, opcionesLocal: [] };
  }

  let lugarId = lugarActualId;
  const lugMatch = buscarLugaresPorTexto(mensaje, lugares);
  if (!lugarId && lugMatch.length === 1) lugarId = lugMatch[0].id;

  const localesDelLugar = lugarId ? locales.filter((l) => l.lugarId === lugarId) : locales;
  if (lugarId && localesDelLugar.length === 1) {
    return { lugarId, localId: localesDelLugar[0].id, opcionesLocal: [] };
  }

  const locMatch = buscarLocalesPorTexto(mensaje, locales, lugarId);
  if (locMatch.length > 1) {
    return { lugarId: locMatch[0].lugarId, opcionesLocal: locMatch };
  }

  // Si el mensaje solo repite el nombre del lugar (ej. "la terraza", "terraza sanfernando"),
  // no forzamos un único local: devolvemos los locales del lugar para que el usuario elija.
  const lugarObj = lugares.find((l) => l.id === lugarId);
  if (lugarObj && coincideNombre(lugarObj.nombre, mensaje)) {
    return { lugarId, opcionesLocal: localesDelLugar };
  }

  if (locMatch.length === 1) {
    return { lugarId: locMatch[0].lugarId, localId: locMatch[0].id, opcionesLocal: [] };
  }

  return { lugarId, opcionesLocal: lugarId ? localesDelLugar : [] };
}
