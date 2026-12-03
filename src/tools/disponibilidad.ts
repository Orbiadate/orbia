import type { Cita, Horario, Negocio, Servicio, SolicitudEstructurada } from "../types";

/**
 * Determina de forma pura si una hora dada pertenece a una franja horaria.
 */
function horaEnFranja(hora: string, franja: SolicitudEstructurada["franjaHora"]): boolean {
  const h = parseInt(hora.split(":")[0], 10);
  if (franja === "manana") return h >= 6 && h < 12;
  if (franja === "tarde") return h >= 12 && h < 19;
  if (franja === "noche") return h >= 19 || h < 6;
  return true;
}

/**
 * Verifica de forma pura si un horario está ocupado por alguna cita activa de cualquier usuario.
 */
export function estaHorarioOcupado(
  horario: Pick<Horario, "negocioId" | "localId" | "fecha" | "hora">,
  citasActuales: readonly Cita[]
): boolean {
  const localObjetivo = horario.localId ?? horario.negocioId;
  return citasActuales.some(
    (c) =>
      c.estado !== "cancelada" &&
      (c.localId === localObjetivo || c.negocioId === horario.negocioId) &&
      c.fecha === horario.fecha &&
      c.hora === horario.hora
  );
}

/**
 * Filtra horarios disponibles considerando las citas activas de todos los usuarios.
 * Función 100% pura: sin mutaciones ni efectos secundarios.
 */
export function filtrarDisponibilidad(
  horarios: readonly Horario[],
  negocios: readonly Negocio[],
  solicitud: SolicitudEstructurada,
  citasActuales: readonly Cita[] = []
): Horario[] {
  return horarios.filter((h) => {
    if (!h.disponible) return false;
    if (solicitud.lugarId && h.lugarId && h.lugarId !== solicitud.lugarId) return false;
    if (estaHorarioOcupado(h, citasActuales)) return false;

    const negocio = negocios.find((n) => n.id === h.negocioId);
    const servicio = negocio?.servicios.find((s: Servicio) => s.id === h.servicioId);
    if (!servicio) return false;

    const coincideServicio = servicio.nombre
      .toLowerCase()
      .includes(solicitud.servicio.toLowerCase());

    return coincideServicio && horaEnFranja(h.hora, solicitud.franjaHora);
  });
}

/**
 * Elige el mejor horario cronológicamente entre las opciones disponibles.
 */
export function elegirMejorHorario(opciones: readonly Horario[]): Horario | undefined {
  return [...opciones].sort((a, b) => a.hora.localeCompare(b.hora))[0];
}

