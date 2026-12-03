import type { LocalMock, LugarMock } from "../../data/lugares.mock";

export type ResolucionLugar =
  | { readonly tipo: "exacto"; readonly lugarId: string; readonly lugarNombre: string }
  | { readonly tipo: "seleccionado"; readonly lugarId: string }
  | {
      readonly tipo: "ambiguo";
      readonly candidatos: readonly { readonly id: string; readonly nombre: string }[];
      readonly pregunta: string;
    }
  | { readonly tipo: "sin_lugar"; readonly pregunta: string };

/**
 * Filtra de forma pura los locales pertenecientes a un lugar (plaza).
 */
export function filtrarLocalesPorLugar(
  locales: readonly LocalMock[],
  lugarId: string
): LocalMock[] {
  return locales.filter((loc) => loc.lugarId === lugarId);
}

/**
 * Obtiene de forma pura las categorías únicas disponibles dentro de un lugar.
 */
export function obtenerCategoriasDeLugar(
  locales: readonly LocalMock[],
  lugarId: string
): string[] {
  const delLugar = filtrarLocalesPorLugar(locales, lugarId);
  return delLugar.reduce<string[]>(
    (acc, loc) => (acc.includes(loc.categoria) ? acc : [...acc, loc.categoria]),
    []
  );
}

/**
 * Filtra de forma pura los locales por lugar y opcionalmente por categoría.
 */
export function filtrarLocalesPorLugarYCategoria(
  locales: readonly LocalMock[],
  lugarId: string,
  categoria?: string
): LocalMock[] {
  const delLugar = filtrarLocalesPorLugar(locales, lugarId);
  if (!categoria || categoria.trim() === "" || categoria.toLowerCase() === "todas") {
    return delLugar;
  }
  const catNorm = categoria.trim().toLowerCase();
  return delLugar.filter((loc) => loc.categoria.toLowerCase() === catNorm);
}

/**
 * Detecta menciones de lugares en un mensaje de chat de forma pura.
 * Si el usuario menciona otro lugar explícito, prioriza ese. Si es ambiguo, pregunta.
 */
export function resolverLugarEnMensaje(
  mensaje: string,
  lugares: readonly LugarMock[],
  lugarSeleccionadoId?: string
): ResolucionLugar {
  const texto = mensaje.toLowerCase();
  const coincidencias = lugares.filter((l) => texto.includes(l.nombre.toLowerCase()));

  if (coincidencias.length === 1) {
    return {
      tipo: "exacto",
      lugarId: coincidencias[0].id,
      lugarNombre: coincidencias[0].nombre,
    };
  }

  if (coincidencias.length > 1) {
    const nombres = coincidencias.map((c) => c.nombre).join(" o ");
    return {
      tipo: "ambiguo",
      candidatos: coincidencias.map((c) => ({ id: c.id, nombre: c.nombre })),
      pregunta: `Mencionaste más de un lugar. ¿En cuál deseas agendar: ${nombres}?`,
    };
  }

  if (/\bplaza\b/.test(texto)) {
    const plazas = lugares.filter((l) => l.nombre.toLowerCase().includes("plaza"));
    if (plazas.length > 1) {
      const nombres = plazas.map((p) => p.nombre).join(" o ");
      return {
        tipo: "ambiguo",
        candidatos: plazas.map((p) => ({ id: p.id, nombre: p.nombre })),
        pregunta: `¿A qué plaza te refieres: ${nombres}?`,
      };
    }
  }

  if (lugarSeleccionadoId && lugares.some((l) => l.id === lugarSeleccionadoId)) {
    return { tipo: "seleccionado", lugarId: lugarSeleccionadoId };
  }

  return {
    tipo: "sin_lugar",
    pregunta: "¿En qué lugar deseas agendar tu cita?",
  };
}
