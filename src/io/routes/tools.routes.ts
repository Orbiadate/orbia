import { Router, Request, Response } from "express";
import { parsearSolicitudConResiliencia } from "../../tools/parse";
import { filtrarDisponibilidad, elegirMejorHorario } from "../../tools/disponibilidad";
import { resolverLugarEnMensaje } from "../../tools/catalogo";
import {
  reservarCita,
  cancelarCita,
  consultarCitas,
  modificarCita,
} from "../../tools/acciones";
import { horariosMock, negociosMock } from "../../../data/negocios.mock";
import { lugaresMock } from "../../../data/lugares.mock";
import { obtenerEstadoCitas } from "./citas.routes";
import type { SolicitudEstructurada, SolicitudUsuario } from "../../types";

export const toolsRouter = Router();

toolsRouter.post("/parse", async (req: Request, res: Response) => {
  const mensaje = req.body?.mensaje || "";
  const nombreUsuario = req.body?.nombreUsuario || "cliente";
  const lugarSeleccionadoId = typeof req.body?.lugarId === "string" ? req.body.lugarId : undefined;
  const resolucionLugar = resolverLugarEnMensaje(mensaje, lugaresMock, lugarSeleccionadoId);

  if (resolucionLugar.tipo === "ambiguo" || resolucionLugar.tipo === "sin_lugar") {
    return res.json({
      ok: true,
      necesitaAclaracion: true,
      pregunta: resolucionLugar.pregunta,
      candidatos: resolucionLugar.tipo === "ambiguo" ? resolucionLugar.candidatos : lugaresMock.map((l) => ({ id: l.id, nombre: l.nombre })),
    });
  }

  const solicitud: SolicitudUsuario = {
    nombreUsuario,
    mensajeOriginal: mensaje,
    servicio: req.body?.servicio || "",
    fechaPreferida: req.body?.fechaPreferida || "2026-12-10",
    horaPreferida: req.body?.horaPreferida || "10:00",
    lugarId: resolucionLugar.lugarId,
  };
  try {
    const resultado = await parsearSolicitudConResiliencia(solicitud);
    res.json({
      ok: true,
      necesitaAclaracion: false,
      data: {
        ...resultado,
        solicitud: { ...resultado.solicitud, lugarId: resolucionLugar.lugarId },
      },
    });
  } catch (error) {
    res.status(500).json({ ok: false, error: (error as Error).message });
  }
});

toolsRouter.get("/disponibilidad", (req: Request, res: Response) => {
  const { negocioId, lugarId, servicio, franjaHora, franjaFecha } = req.query;
  const solicitud: SolicitudEstructurada = {
    nombreUsuario: "cliente",
    intencion: "agendar",
    servicio: typeof servicio === "string" ? servicio : "",
    franjaHora: (franjaHora as any) || "sin_especificar",
    franjaFecha: (franjaFecha as any) || "sin_especificar",
    fechaPreferida: "2026-12-10",
    horaPreferida: "10:00",
    lugarId: typeof lugarId === "string" && lugarId.length > 0 ? lugarId : undefined,
  };

  const pool = typeof negocioId === "string"
    ? horariosMock.filter((h) => h.negocioId === negocioId)
    : horariosMock;

  const disponibles = filtrarDisponibilidad(pool, negociosMock, solicitud, obtenerEstadoCitas());
  const mejor = elegirMejorHorario(disponibles);
  res.json({ ok: true, horarios: disponibles, mejor });
});

toolsRouter.post("/acciones", (req: Request, res: Response) => {
  const { accion, citas = [], ...payload } = req.body || {};
  switch (accion) {
    case "reservar": {
      const { usuario, horario } = payload;
      const nuevas = reservarCita(citas, usuario, horario);
      return res.json({ ok: true, citas: nuevas });
    }
    case "cancelar": {
      const { citaId } = payload;
      const nuevas = cancelarCita(citas, citaId);
      return res.json({ ok: true, citas: nuevas });
    }
    case "consultar": {
      const { usuario, filtro } = payload;
      const encontradas = consultarCitas(citas, usuario, filtro);
      return res.json({ ok: true, citas: encontradas });
    }
    case "modificar": {
      const { citaId, nuevoHorario } = payload;
      const nuevas = modificarCita(citas, citaId, nuevoHorario);
      return res.json({ ok: true, citas: nuevas });
    }
    default:
      return res.status(400).json({ ok: false, error: "Acción no reconocida" });
  }
});
