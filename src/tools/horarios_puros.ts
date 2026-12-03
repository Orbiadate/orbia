import type { Cita } from "../types";

export function aMinutos(hhmm: string): number {
  const match = /^(\d{1,2}):(\d{2})$/.exec(hhmm.trim());
  if (!match) return -1;
  const h = parseInt(match[1], 10);
  const m = parseInt(match[2], 10);
  if (h < 0 || h > 23 || m < 0 || m > 59) return -1;
  return h * 60 + m;
}

export function aHHMM(minutos: number): string {
  const h = Math.floor(minutos / 60);
  const m = minutos % 60;
  return `${String(h).padStart(2, "0")}:${String(m).padStart(2, "0")}`;
}

export function seEmpalman(
  inicioA: string,
  duracionA: number,
  inicioB: string,
  duracionB: number
): boolean {
  const a0 = aMinutos(inicioA);
  const b0 = aMinutos(inicioB);
  if (a0 < 0 || b0 < 0) return false;
  return a0 < b0 + duracionB && b0 < a0 + duracionA;
}

export function esFechaHoraPasada(
  fecha: string,
  hora: string,
  ahoraFecha: string,
  ahoraHora: string
): boolean {
  if (fecha < ahoraFecha) return true;
  if (fecha === ahoraFecha && aMinutos(hora) <= aMinutos(ahoraHora)) return true;
  return false;
}

export function estaDentroDeHorarioLocal(
  horaInicio: string,
  duracionMinutos: number,
  horaApertura: string,
  horaCierre: string
): boolean {
  const inicio = aMinutos(horaInicio);
  const apertura = aMinutos(horaApertura);
  const cierre = aMinutos(horaCierre);
  if (inicio < 0 || apertura < 0 || cierre < 0) return false;
  return inicio >= apertura && inicio + duracionMinutos <= cierre;
}

export interface ParamsCalculoHorarios {
  readonly fecha: string;
  readonly horaApertura: string;
  readonly horaCierre: string;
  readonly duracionMinutos: number;
  readonly citasLocalFecha: readonly Pick<Cita, "hora" | "duracionMinutos" | "estado">[];
  readonly ahoraFecha: string;
  readonly ahoraHora: string;
  readonly pasoMinutos?: number;
}

export function calcularHorariosLibres(params: ParamsCalculoHorarios): string[] {
  const apertura = aMinutos(params.horaApertura);
  const cierre = aMinutos(params.horaCierre);
  const paso = params.pasoMinutos ?? 30;
  if (apertura < 0 || cierre < 0 || params.duracionMinutos <= 0 || paso <= 0) return [];

  const activas = params.citasLocalFecha.filter((c) => c.estado !== "cancelada");
  const libres: string[] = [];

  for (let min = apertura; min + params.duracionMinutos <= cierre; min += paso) {
    const hora = aHHMM(min);
    if (esFechaHoraPasada(params.fecha, hora, params.ahoraFecha, params.ahoraHora)) {
      continue;
    }
    const choca = activas.some((c) =>
      seEmpalman(hora, params.duracionMinutos, c.hora, c.duracionMinutos ?? 30)
    );
    if (!choca) {
      libres.push(hora);
    }
  }
  return libres;
}

export interface ParamsValidacionReserva {
  readonly fecha: string;
  readonly hora: string;
  readonly duracionMinutos: number;
  readonly horaApertura: string;
  readonly horaCierre: string;
  readonly citasLocalFecha: readonly Pick<Cita, "hora" | "duracionMinutos" | "estado">[];
  readonly ahoraFecha: string;
  readonly ahoraHora: string;
}

export type ResultadoValidacionSlot =
  | { readonly ok: true }
  | { readonly ok: false; readonly codigo: 400 | 409; readonly error: string };

export function validarReservaSlot(params: ParamsValidacionReserva): ResultadoValidacionSlot {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(params.fecha) || aMinutos(params.hora) < 0) {
    return { ok: false, codigo: 400, error: "Formato de fecha u hora inválido" };
  }
  if (esFechaHoraPasada(params.fecha, params.hora, params.ahoraFecha, params.ahoraHora)) {
    return { ok: false, codigo: 400, error: "No se pueden agendar citas en fechas u horas pasadas" };
  }
  if (!estaDentroDeHorarioLocal(params.hora, params.duracionMinutos, params.horaApertura, params.horaCierre)) {
    return {
      ok: false,
      codigo: 400,
      error: `El horario ${params.hora} está fuera del horario de atención (${params.horaApertura}-${params.horaCierre})`,
    };
  }
  const activas = params.citasLocalFecha.filter((c) => c.estado !== "cancelada");
  const choca = activas.some((c) =>
    seEmpalman(params.hora, params.duracionMinutos, c.hora, c.duracionMinutos ?? 30)
  );
  if (choca) {
    return { ok: false, codigo: 409, error: "El horario seleccionado se empalma con otra cita" };
  }
  return { ok: true };
}
