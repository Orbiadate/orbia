import { Router, Request, Response } from "express";
import type { Cita } from "../../types";
import { resolverUsuarioActual } from "./auth.routes";
import {
  consultarCitasPorUserId,
  cancelarCita,
  modificarCita,
  reservarCita,
  migrarYLimpiarCitas,
} from "../../tools/acciones";
import { estaHorarioOcupado } from "../../tools/disponibilidad";
import { horariosMock, negociosMock } from "../../../data/negocios.mock";
import { obtenerLocalPorId, obtenerLugarPorId } from "../../../data/lugares.mock";

export const citasRouter = Router();

let estadoCitas: Cita[] = [];

function enriquecerCita(cita: Cita) {
  const lugar = obtenerLugarPorId(cita.lugarId);
  const local = obtenerLocalPorId(cita.localId) || negociosMock.find((n) => n.id === cita.negocioId);
  const servicio = local?.servicios?.find((s) => s.id === cita.servicioId);
  return {
    ...cita,
    lugarNombre: lugar?.nombre ?? cita.lugarId,
    localNombre: local?.nombre ?? cita.localId,
    servicioNombre: servicio?.nombre ?? cita.servicioId,
  };
}

export function obtenerEstadoCitas(): Cita[] {
  return estadoCitas;
}

export function actualizarEstadoCitas(nuevas: readonly Partial<Cita>[]): void {
  estadoCitas = migrarYLimpiarCitas(nuevas);
}

citasRouter.get("/", async (req: Request, res: Response) => {
  const usuario = await resolverUsuarioActual(req);
  if (!usuario) {
    return res.status(401).json({ ok: false, error: "No autenticado" });
  }
  const citas = consultarCitasPorUserId(estadoCitas, usuario.id, { incluirCanceladas: true }).map(enriquecerCita);
  return res.json({ ok: true, citas });
});

citasRouter.post("/", async (req: Request, res: Response) => {
  const usuario = await resolverUsuarioActual(req);
  if (!usuario) {
    return res.status(401).json({ ok: false, error: "No autenticado" });
  }
  const { horarioId, horario, lugarId, localId } = req.body || {};

  const targetHorario =
    horario || (horarioId ? horariosMock.find((h) => h.id === horarioId) : undefined);

  if (!targetHorario) {
    return res.status(400).json({ ok: false, error: "Horario no especificado o inválido" });
  }
  if (estaHorarioOcupado(targetHorario, estadoCitas)) {
    return res.status(409).json({ ok: false, error: "El horario seleccionado ya está ocupado" });
  }

  estadoCitas = reservarCita(estadoCitas, usuario.nombre, targetHorario, {
    userId: usuario.id,
    lugarId,
    localId,
  });
  const creada = enriquecerCita(estadoCitas[estadoCitas.length - 1]);
  const citasUsuario = consultarCitasPorUserId(estadoCitas, usuario.id, { incluirCanceladas: true }).map(enriquecerCita);
  return res.status(201).json({ ok: true, cita: creada, citas: citasUsuario });
});

citasRouter.post("/:id/cancelar", async (req: Request, res: Response) => {
  const usuario = await resolverUsuarioActual(req);
  if (!usuario) {
    return res.status(401).json({ ok: false, error: "No autenticado" });
  }
  const citaId = String(req.params.id);
  const propia = estadoCitas.find((c) => c.id === citaId && c.userId === usuario.id);
  if (!propia) {
    return res.status(404).json({ ok: false, error: "Cita no encontrada para este usuario" });
  }

  estadoCitas = cancelarCita(estadoCitas, citaId, usuario.id);
  const citasUsuario = consultarCitasPorUserId(estadoCitas, usuario.id, { incluirCanceladas: true }).map(enriquecerCita);
  return res.json({ ok: true, mensaje: "Cita cancelada", citas: citasUsuario });
});

citasRouter.post("/:id/modificar", async (req: Request, res: Response) => {
  const usuario = await resolverUsuarioActual(req);
  if (!usuario) {
    return res.status(401).json({ ok: false, error: "No autenticado" });
  }
  const citaId = String(req.params.id);
  const propia = estadoCitas.find((c) => c.id === citaId && c.userId === usuario.id);
  if (!propia) {
    return res.status(404).json({ ok: false, error: "Cita no encontrada para este usuario" });
  }

  const { horarioId, horario } = req.body || {};
  const targetHorario =
    horario || (horarioId ? horariosMock.find((h) => h.id === horarioId) : undefined);

  if (!targetHorario) {
    return res.status(400).json({ ok: false, error: "Horario no especificado" });
  }
  const otrasCitas = estadoCitas.filter((c) => c.id !== citaId);
  if (estaHorarioOcupado(targetHorario, otrasCitas)) {
    return res.status(409).json({ ok: false, error: "El nuevo horario ya está ocupado" });
  }

  estadoCitas = modificarCita(estadoCitas, citaId, targetHorario, usuario.id);
  const citasUsuario = consultarCitasPorUserId(estadoCitas, usuario.id, { incluirCanceladas: true }).map(enriquecerCita);
  return res.json({ ok: true, mensaje: "Cita modificada", citas: citasUsuario });
});
