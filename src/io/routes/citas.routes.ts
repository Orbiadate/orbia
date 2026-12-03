import { Router, Request, Response } from "express";
import type { Cita } from "../../types";
import { resolverUsuarioActual } from "./auth.routes";
import {
  cancelarCita,
  modificarCita,
  reservarCita,
  migrarYLimpiarCitas,
} from "../../tools/acciones";
import { estaHorarioOcupado } from "../../tools/disponibilidad";
import {
  listarTodasCitas,
  listarCitasPorUsuario,
  insertarCita,
  actualizarEstadoCita,
  actualizarHorarioCita,
  reemplazarCitas,
} from "../citas_repositorio";
import { horariosMock } from "../../../data/negocios.mock";

export const citasRouter = Router();

export function obtenerEstadoCitas(): Cita[] {
  return listarTodasCitas();
}

export function actualizarEstadoCitas(nuevas: readonly Partial<Cita>[]): void {
  reemplazarCitas(migrarYLimpiarCitas(nuevas));
}

citasRouter.get("/", async (req: Request, res: Response) => {
  const usuario = await resolverUsuarioActual(req);
  if (!usuario) {
    return res.status(401).json({ ok: false, error: "No autenticado" });
  }
  const citas = listarCitasPorUsuario(usuario.id);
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

  const todas = listarTodasCitas();
  if (estaHorarioOcupado(targetHorario, todas)) {
    return res.status(409).json({ ok: false, error: "El horario seleccionado ya está ocupado" });
  }

  const nuevas = reservarCita(todas, usuario.nombre, targetHorario, {
    userId: usuario.id,
    lugarId,
    localId,
  });
  const nuevaCita = nuevas[nuevas.length - 1];
  insertarCita(nuevaCita);

  const citasUsuario = listarCitasPorUsuario(usuario.id);
  const creada = citasUsuario.find((c) => c.id === nuevaCita.id) ?? nuevaCita;
  return res.status(201).json({ ok: true, cita: creada, citas: citasUsuario });
});

citasRouter.post("/:id/cancelar", async (req: Request, res: Response) => {
  const usuario = await resolverUsuarioActual(req);
  if (!usuario) {
    return res.status(401).json({ ok: false, error: "No autenticado" });
  }
  const citaId = String(req.params.id);
  const citasUsuario = listarCitasPorUsuario(usuario.id);
  if (!citasUsuario.some((c) => c.id === citaId)) {
    return res.status(404).json({ ok: false, error: "Cita no encontrada para este usuario" });
  }

  const actualizadas = cancelarCita(citasUsuario, citaId, usuario.id);
  const cancelada = actualizadas.find((c) => c.id === citaId);
  if (cancelada) {
    actualizarEstadoCita(citaId, usuario.id, cancelada.estado);
  }
  return res.json({ ok: true, mensaje: "Cita cancelada", citas: listarCitasPorUsuario(usuario.id) });
});

citasRouter.post("/:id/modificar", async (req: Request, res: Response) => {
  const usuario = await resolverUsuarioActual(req);
  if (!usuario) {
    return res.status(401).json({ ok: false, error: "No autenticado" });
  }
  const citaId = String(req.params.id);
  const citasUsuario = listarCitasPorUsuario(usuario.id);
  if (!citasUsuario.some((c) => c.id === citaId)) {
    return res.status(404).json({ ok: false, error: "Cita no encontrada para este usuario" });
  }

  const { horarioId, horario } = req.body || {};
  const targetHorario =
    horario || (horarioId ? horariosMock.find((h) => h.id === horarioId) : undefined);

  if (!targetHorario) {
    return res.status(400).json({ ok: false, error: "Horario no especificado" });
  }
  const otrasCitas = listarTodasCitas().filter((c) => c.id !== citaId);
  if (estaHorarioOcupado(targetHorario, otrasCitas)) {
    return res.status(409).json({ ok: false, error: "El nuevo horario ya está ocupado" });
  }

  const actualizadas = modificarCita(citasUsuario, citaId, targetHorario, usuario.id);
  const modificada = actualizadas.find((c) => c.id === citaId);
  if (modificada) {
    actualizarHorarioCita(modificada);
  }
  return res.json({ ok: true, mensaje: "Cita modificada", citas: listarCitasPorUsuario(usuario.id) });
});
