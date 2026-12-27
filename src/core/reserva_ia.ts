// Lógica pura de validación, sanitización y preguntas de la reserva con IA (sin I/O).
import { resolverCoincidenciaLugarYLocal } from "./coincidencia_ia";

export interface CatalogoLocalMinimo {
  readonly id: string;
  readonly lugarId: string;
  readonly nombre: string;
  readonly horaApertura: string;
  readonly horaCierre: string;
}

export interface CatalogoLugarMinimo {
  readonly id: string;
  readonly nombre: string;
}

export interface BorradorReservaIA {
  readonly lugarId?: string;
  readonly localId?: string;
  readonly personas?: number;
  readonly fecha?: string;
  readonly hora?: string;
}

export interface RespuestaCrudaIA {
  readonly lugarId?: unknown;
  readonly localId?: unknown;
  readonly personas?: unknown;
  readonly fecha?: unknown;
  readonly hora?: unknown;
  readonly horaAmbigua?: unknown;
  readonly opcionesHora?: unknown;
  readonly respuestaCorta?: unknown;
}

export interface ResultadoValidacionIA {
  readonly borrador: BorradorReservaIA;
  readonly faltantes: readonly string[];
  readonly ambiguedad?: { readonly campo: "hora"; readonly opciones: readonly string[]; readonly pregunta: string };
  readonly opcionesLocal?: readonly { readonly id: string; readonly nombre: string }[];
  readonly pregunta: string | null;
  readonly listoParaCroquis: boolean;
}

export function sanitizarMensajeSinPII(mensaje: string): string {
  return mensaje
    .replace(/[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}/g, "[correo]")
    .replace(/(\+?\d[\d\s\-().]{6,}\d)/g, "[telefono]")
    .trim();
}

export function obtenerAhoraMexicoCity(ahora: Date = new Date()): { fecha: string; hora: string } {
  const fmt = new Intl.DateTimeFormat("en-CA", {
    timeZone: "America/Mexico_City",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hour12: false,
  });
  const partes = fmt.formatToParts(ahora);
  const get = (t: string) => partes.find((p) => p.type === t)?.value ?? "00";
  const hh = get("hour") === "24" ? "00" : get("hour");
  return { fecha: `${get("year")}-${get("month")}-${get("day")}`, hora: `${hh}:${get("minute")}` };
}

function aMinutos(hhmm: string): number {
  const m = /^(\d{2}):(\d{2})$/.exec(hhmm.trim());
  if (!m) return -1;
  const h = parseInt(m[1], 10);
  const min = parseInt(m[2], 10);
  return h >= 0 && h <= 23 && min >= 0 && min <= 59 ? h * 60 + min : -1;
}

function detectarHoraAmbiguaEnTexto(mensaje: string, local?: CatalogoLocalMinimo): string[] | null {
  if (/(am|pm|(?:de|en|por)\s+la\s+mañana|tarde|noche|hrs|\d{1,2}:\d{2})/i.test(mensaje)) return null;
  const match = /\b(?:a\s+las\s+|las\s+)(\d{1,2})\b/i.exec(mensaje);
  if (!match) return null;
  const h = parseInt(match[1], 10);
  if (h < 1 || h > 11) return null;
  const op1 = `${String(h).padStart(2, "0")}:00`;
  const op2 = `${String(h + 12).padStart(2, "0")}:00`;
  if (!local) return [op1, op2];
  const aper = aMinutos(local.horaApertura);
  const cier = aMinutos(local.horaCierre);
  const validas = [op1, op2].filter((op) => {
    const m = aMinutos(op);
    return m >= aper && m < cier;
  });
  return validas.length > 1 ? validas : null;
}

export function validarBorradorIA(params: {
  readonly cruda: RespuestaCrudaIA;
  readonly previo: BorradorReservaIA;
  readonly mensajeUsuario: string;
  readonly lugares: readonly CatalogoLugarMinimo[];
  readonly locales: readonly CatalogoLocalMinimo[];
  readonly ahoraFecha: string;
  readonly ahoraHora: string;
}): ResultadoValidacionIA {
  const { cruda, previo, mensajeUsuario, lugares, locales, ahoraFecha, ahoraHora } = params;

  const candLugar = typeof cruda.lugarId === "string" ? cruda.lugarId.trim() : previo.lugarId;
  let lugarValido = lugares.find((l) => l.id === candLugar)?.id;

  const candLocal = typeof cruda.localId === "string" ? cruda.localId.trim() : previo.localId;
  let localObj = locales.find((l) => l.id === candLocal && (!lugarValido || l.lugarId === lugarValido));
  let opcionesLocal: { readonly id: string; readonly nombre: string }[] = [];

  if (!localObj) {
    const resLoc = resolverCoincidenciaLugarYLocal({
      mensaje: mensajeUsuario,
      lugarActualId: lugarValido,
      lugares,
      locales,
    });
    if (resLoc.lugarId) lugarValido = resLoc.lugarId;
    if (resLoc.localId) {
      localObj = locales.find((l) => l.id === resLoc.localId);
    } else if (resLoc.opcionesLocal.length > 0) {
      opcionesLocal = resLoc.opcionesLocal.map((l) => ({ id: l.id, nombre: l.nombre }));
    }
  }
  const localValido = localObj?.id;
  const lugarFinal = localObj?.lugarId ?? lugarValido;

  let personasValido = previo.personas;
  if (typeof cruda.personas === "number" && Number.isInteger(cruda.personas) && cruda.personas >= 1 && cruda.personas <= 24) {
    personasValido = cruda.personas;
  }

  let fechaValida = previo.fecha;
  if (typeof cruda.fecha === "string" && /^\d{4}-\d{2}-\d{2}$/.test(cruda.fecha.trim())) {
    const f = cruda.fecha.trim();
    if (f >= ahoraFecha) fechaValida = f;
  }

  const ambigTexto = detectarHoraAmbiguaEnTexto(mensajeUsuario, localObj);
  const ambigIA = cruda.horaAmbigua === true && Array.isArray(cruda.opcionesHora)
    ? cruda.opcionesHora.map(String).filter((h) => aMinutos(h) >= 0)
    : null;
  const opcionesAmbiguas = ambigTexto ?? (ambigIA && ambigIA.length > 1 ? ambigIA : null);

  let horaValida = previo.hora;
  if (opcionesAmbiguas) {
    horaValida = undefined;
  } else if (typeof cruda.hora === "string" && aMinutos(cruda.hora.trim()) >= 0) {
    const h = cruda.hora.trim();
    const minH = aMinutos(h);
    const dentroHorario = !localObj || (minH >= aMinutos(localObj.horaApertura) && minH < aMinutos(localObj.horaCierre));
    const esPasadaHoy = fechaValida === ahoraFecha && minH <= aMinutos(ahoraHora);
    if (dentroHorario && !esPasadaHoy) horaValida = h;
  }

  const borrador: BorradorReservaIA = {
    ...(lugarFinal ? { lugarId: lugarFinal } : {}), ...(localValido ? { localId: localValido } : {}),
    ...(personasValido ? { personas: personasValido } : {}), ...(fechaValida ? { fecha: fechaValida } : {}),
    ...(horaValida ? { hora: horaValida } : {}),
  };
  const faltantes = [
    ...(!borrador.lugarId ? ["lugar"] : []), ...(!borrador.localId ? ["local"] : []),
    ...(!borrador.personas ? ["personas"] : []), ...(!borrador.fecha ? ["fecha"] : []), ...(!borrador.hora ? ["hora"] : []),
  ];
  if (opcionesAmbiguas) {
    const p = `¿Te refieres a ${opcionesAmbiguas.join(" o ")} hrs?`;
    return { borrador, faltantes, ambiguedad: { campo: "hora", opciones: opcionesAmbiguas, pregunta: p }, pregunta: p, listoParaCroquis: false };
  }
  const lugarNombre = lugares.find((l) => l.id === borrador.lugarId)?.nombre;
  const preguntas: Record<string, string> = {
    lugar: "¿En qué lugar te gustaría reservar (Terraza de San Fernando, Apple o Plaza Zentralia)?",
    local: lugarNombre ? `¿En qué local de ${lugarNombre} prefieres reservar?` : "¿En qué restaurante o local prefieres reservar?",
    personas: "¿Para cuántas personas será la mesa?",
    fecha: "¿Para qué fecha futura deseas reservar?",
    hora: localObj ? `¿A qué hora te gustaría (${localObj.horaApertura} a ${localObj.horaCierre})?` : "¿A qué hora deseas tu reserva?",
  };
  return {
    borrador, faltantes,
    ...(opcionesLocal.length > 0 && faltantes[0] === "local" ? { opcionesLocal } : {}),
    pregunta: faltantes.length > 0 ? preguntas[faltantes[0]] : null, listoParaCroquis: faltantes.length === 0,
  };
}
