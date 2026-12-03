import { Router, Request, Response } from "express";
import type { Cita } from "../../types";
import { resolverUsuarioActual } from "./auth.routes";
import { cancelarCita, migrarYLimpiarCitas } from "../../tools/acciones";
import {
  listarTodasCitas,
  listarCitasPorUsuario,
  reservarCitaAtomica,
  modificarCitaAtomica,
  actualizarEstadoCita,
  reemplazarCitas,
} from "../citas_repositorio";
import { buscarLocalDb, buscarServicioEnLocalDb } from "../catalogo_repositorio";
import { horariosMock } from "../../../data/negocios.mock";

export const citasRouter = Router();

function obtenerAhoraLocal(): { fecha: string; hora: string } {
  const ahora = new Date();
  const y = ahora.getFullYear();
  const m = String(ahora.getMonth() + 1).padStart(2, "0");
  const d = String(ahora.getDate()).padStart(2, "0");
  const hh = String(ahora.getHours()).padStart(2, "0");
  const mm = String(ahora.getMinutes()).padStart(2, "0");
  return { fecha: `${y}-${m}-${d}`, hora: `${hh}:${mm}` };
}

export function obtenerEstadoCitas(): Cita[] {
  return listarTodasCitas();
}

export function actualizarEstadoCitas(nuevas: readonly Partial<Cita>[]): void {
  reemplazarCitas(migrarYLimpiarCitas(nuevas));
}

citasRouter.get("/", async (req: Request, res: Response) => {
  const usuario = await resolverUsuarioActual(req);
  if (!usuario) return res.status(401).json({ ok: false, error: "No autenticado" });
  return res.json({ ok: true, citas: listarCitasPorUsuario(usuario.id) });
});

citasRouter.post("/", async (req: Request, res: Response) => {
  const usuario = await resolverUsuarioActual(req);
  if (!usuario) return res.status(401).json({ ok: false, error: "No autenticado" });

  const { horarioId, horario, localId: bodyLocal, servicioId: bodyServ, fecha: bodyFecha, hora: bodyHora } = req.body || {};
  const slot = horario || (horarioId ? horariosMock.find((h) => h.id === horarioId) : undefined);

  const localId = String(bodyLocal || slot?.localId || slot?.negocioId || "");
  const servicioId = String(bodyServ || slot?.servicioId || "");
  const fecha = String(bodyFecha || slot?.fecha || "");
  const hora = String(bodyHora || slot?.hora || "");

  const local = localId ? buscarLocalDb(localId) : null;
  const servicio = local && servicioId ? buscarServicioEnLocalDb(servicioId, local.id) : null;
  if (!local || !servicio) {
    return res.status(400).json({ ok: false, error: "Local o servicio inválido" });
  }

  const ahora = obtenerAhoraLocal();
  const resultado = reservarCitaAtomica({
    userId: usuario.id,
    usuario: usuario.nombre,
    lugarId: local.lugarId,
    localId: local.id,
    servicioId: servicio.id,
    fecha,
    hora,
    duracionMinutos: servicio.duracionMinutos,
    horaApertura: local.horaApertura,
    horaCierre: local.horaCierre,
    ahoraFecha: ahora.fecha,
    ahoraHora: ahora.hora,
  });

  if (!resultado.ok) {
    return res.status(resultado.codigo).json({ ok: false, error: resultado.error });
  }
  const citasUsuario = listarCitasPorUsuario(usuario.id);
  const creada = citasUsuario.find((c) => c.id === resultado.cita.id) ?? resultado.cita;
  return res.status(201).json({ ok: true, cita: creada, citas: citasUsuario });
});

citasRouter.post("/:id/cancelar", async (req: Request, res: Response) => {
  const usuario = await resolverUsuarioActual(req);
  if (!usuario) return res.status(401).json({ ok: false, error: "No autenticado" });

  const citaId = String(req.params.id);
  const citasUsuario = listarCitasPorUsuario(usuario.id);
  if (!citasUsuario.some((c) => c.id === citaId)) {
    return res.status(404).json({ ok: false, error: "Cita no encontrada para este usuario" });
  }

  const actualizadas = cancelarCita(citasUsuario, citaId, usuario.id);
  const cancelada = actualizadas.find((c) => c.id === citaId);
  if (cancelada) actualizarEstadoCita(citaId, usuario.id, cancelada.estado);
  return res.json({ ok: true, mensaje: "Cita cancelada", citas: listarCitasPorUsuario(usuario.id) });
});

citasRouter.post("/:id/modificar", async (req: Request, res: Response) => {
  const usuario = await resolverUsuarioActual(req);
  if (!usuario) return res.status(401).json({ ok: false, error: "No autenticado" });

  const citaId = String(req.params.id);
  const citasUsuario = listarCitasPorUsuario(usuario.id);
  const actual = citasUsuario.find((c) => c.id === citaId);
  if (!actual) return res.status(404).json({ ok: false, error: "Cita no encontrada para este usuario" });

  const { horario, localId: bodyLocal, servicioId: bodyServ, fecha: bodyFecha, hora: bodyHora } = req.body || {};
  const localId = String(bodyLocal || horario?.localId || horario?.negocioId || actual.localId);
  const servicioId = String(bodyServ || horario?.servicioId || actual.servicioId);
  const fecha = String(bodyFecha || horario?.fecha || "");
  const hora = String(bodyHora || horario?.hora || "");

  const local = buscarLocalDb(localId);
  const servicio = local ? buscarServicioEnLocalDb(servicioId, local.id) : null;
  if (!local || !servicio) {
    return res.status(400).json({ ok: false, error: "Local o servicio inválido" });
  }

  const ahora = obtenerAhoraLocal();
  const resMod = modificarCitaAtomica(citaId, {
    userId: usuario.id,
    usuario: usuario.nombre,
    lugarId: local.lugarId,
    localId: local.id,
    servicioId: servicio.id,
    fecha,
    hora,
    duracionMinutos: servicio.duracionMinutos,
    horaApertura: local.horaApertura,
    horaCierre: local.horaCierre,
    ahoraFecha: ahora.fecha,
    ahoraHora: ahora.hora,
  });

  if (!resMod.ok) return res.status(resMod.codigo).json({ ok: false, error: resMod.error });
  return res.json({ ok: true, mensaje: "Cita modificada", citas: listarCitasPorUsuario(usuario.id) });
});
