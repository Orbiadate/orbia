import { Router, Request, Response } from "express";
import { parsearSolicitudConResiliencia } from "../../tools/parse";
import { filtrarDisponibilidad, elegirMejorHorario } from "../../tools/disponibilidad";
import { resolverLugarEnMensaje } from "../../tools/catalogo";
import { reservarCita, cancelarCita, consultarCitas, modificarCita } from "../../tools/acciones";
import { horariosMock, negociosMock } from "../../../data/negocios.mock";
import { lugaresMock } from "../../../data/lugares.mock";
import { obtenerEstadoCitas } from "./citas.routes";
import { resolverUsuarioActual } from "./auth.routes";
import { interpretarReservaConIA } from "../llm";
import { obtenerAhoraMexicoCity, type CatalogoLocalMinimo, type CatalogoLugarMinimo } from "../../core/reserva_ia";
import type { SolicitudEstructurada, SolicitudUsuario } from "../../types";

export const toolsRouter = Router();

// TODO(Fase C): Migrar contadores diarios de mensajes IA a Supabase.
const LIMITE_USUARIO_DIA = 20;
const LIMITE_IP_DIA = 120;
const LIMITE_GLOBAL_DIA = 1000;
let fechaContadores = "";
const conteoPorUsuario = new Map<string, number>();
const conteoPorIp = new Map<string, number>();
let conteoGlobal = 0;

export function reiniciarContadoresIA(): void {
  fechaContadores = "";
  conteoPorUsuario.clear();
  conteoPorIp.clear();
  conteoGlobal = 0;
}

const LUGARES_PILOTO: readonly CatalogoLugarMinimo[] = [
  { id: "terraza-san-fernando", nombre: "Terraza de San Fernando" },
  { id: "apple-colima", nombre: "Apple" },
  { id: "plaza-zentralia", nombre: "Plaza Zentralia" },
];

const LOCALES_PILOTO: readonly CatalogoLocalMinimo[] = [
  { id: "loc-tsf-1", lugarId: "terraza-san-fernando", nombre: "Terraza de San Fernando · Cocina Central", horaApertura: "13:00", horaCierre: "22:00" },
  { id: "loc-tsf-2", lugarId: "terraza-san-fernando", nombre: "Café Jardín San Fernando", horaApertura: "08:00", horaCierre: "16:00" },
  { id: "loc-tsf-3", lugarId: "terraza-san-fernando", nombre: "El Filo Barber Club", horaApertura: "10:00", horaCierre: "20:00" },
  { id: "loc-app-1", lugarId: "apple-colima", nombre: "Apple · Salón Principal", horaApertura: "13:00", horaCierre: "23:00" },
  { id: "loc-app-2", lugarId: "apple-colima", nombre: "Apple · Terraza Lounge", horaApertura: "17:00", horaCierre: "23:00" },
  { id: "loc-app-3", lugarId: "apple-colima", nombre: "Studio Aura Colima", horaApertura: "10:00", horaCierre: "19:00" },
  { id: "loc-zen-1", lugarId: "plaza-zentralia", nombre: "Trattoria Zentralia", horaApertura: "12:00", horaCierre: "22:00" },
  { id: "loc-zen-2", lugarId: "plaza-zentralia", nombre: "Barbería Zentralia", horaApertura: "10:00", horaCierre: "20:00" },
  { id: "loc-zen-3", lugarId: "plaza-zentralia", nombre: "Clínica Vital", horaApertura: "09:00", horaCierre: "18:00" },
];

toolsRouter.post("/chat-reserva", async (req: Request, res: Response) => {
  const origenPermitido = process.env.FRONTEND_ORIGIN || "http://localhost:8080";
  const origenReq = req.headers.origin;
  if (origenReq && origenReq !== origenPermitido && !/^http:\/\/localhost:\d+$/.test(origenReq)) {
    return res.status(403).json({ ok: false, error: "Origen no permitido por CORS" });
  }
  if (origenReq) res.header("Access-Control-Allow-Origin", origenReq);

  const usuario = await resolverUsuarioActual(req);
  if (!usuario) return res.status(401).json({ ok: false, error: "Sesión requerida para usar el asistente" });

  const hoy = obtenerAhoraMexicoCity().fecha;
  if (fechaContadores !== hoy) { reiniciarContadoresIA(); fechaContadores = hoy; }

  const ip = req.ip || req.socket.remoteAddress || "desconocida";
  const usadosUser = conteoPorUsuario.get(usuario.id) ?? 0;
  const usadosIp = conteoPorIp.get(ip) ?? 0;
  if (conteoGlobal >= LIMITE_GLOBAL_DIA) {
    return res.status(429).json({ ok: false, error: "Límite diario global del asistente alcanzado. Usa el modo manual." });
  }
  if (usadosIp >= LIMITE_IP_DIA) {
    return res.status(429).json({ ok: false, error: "Demasiadas solicitudes desde esta red. Usa el modo manual." });
  }
  if (usadosUser >= LIMITE_USUARIO_DIA) {
    return res.status(429).json({ ok: false, error: "Alcanzaste tu límite de 20 mensajes por hoy. Puedes continuar manualmente.", mensajesRestantes: 0 });
  }

  const mensaje = typeof req.body?.mensaje === "string" ? req.body.mensaje.trim() : "";
  if (!mensaje) return res.status(400).json({ ok: false, error: "Escribe un mensaje para el asistente." });

  const resultado = await interpretarReservaConIA({
    mensaje,
    borradorPrevio: typeof req.body?.borrador === "object" && req.body.borrador ? req.body.borrador : {},
    lugares: LUGARES_PILOTO,
    locales: LOCALES_PILOTO,
    conversacionId: typeof req.body?.conversacionId === "string" ? req.body.conversacionId : `conv-${usuario.id}`,
  });

  if (!resultado.ok) {
    return res.status(502).json({ ok: false, error: resultado.error, mensajesRestantes: LIMITE_USUARIO_DIA - usadosUser });
  }

  conteoPorUsuario.set(usuario.id, usadosUser + 1);
  conteoPorIp.set(ip, usadosIp + 1);
  conteoGlobal++;
  const restantes = LIMITE_USUARIO_DIA - (usadosUser + 1);
  return res.json({
    ok: true,
    borrador: resultado.validacion.borrador,
    faltantes: resultado.validacion.faltantes,
    ambiguedad: resultado.validacion.ambiguedad ?? null,
    opcionesLocal: resultado.validacion.opcionesLocal ?? [],
    pregunta: resultado.validacion.pregunta,
    listoParaCroquis: resultado.validacion.listoParaCroquis,
    tokensUsados: resultado.tokensUsados,
    mensajesRestantes: restantes,
  });
});

toolsRouter.post("/parse", async (req: Request, res: Response) => {
  const mensaje = req.body?.mensaje || "";
  const nombreUsuario = req.body?.nombreUsuario || "cliente";
  const lugarSeleccionadoId = typeof req.body?.lugarId === "string" ? req.body.lugarId : undefined;
  const resolucionLugar = resolverLugarEnMensaje(mensaje, lugaresMock, lugarSeleccionadoId);
  if (resolucionLugar.tipo === "ambiguo" || resolucionLugar.tipo === "sin_lugar") {
    return res.json({
      ok: true, necesitaAclaracion: true, pregunta: resolucionLugar.pregunta,
      candidatos: resolucionLugar.tipo === "ambiguo" ? resolucionLugar.candidatos : lugaresMock.map((l) => ({ id: l.id, nombre: l.nombre })),
    });
  }
  const solicitud: SolicitudUsuario = {
    nombreUsuario, mensajeOriginal: mensaje, servicio: req.body?.servicio || "",
    fechaPreferida: req.body?.fechaPreferida || "2026-12-10", horaPreferida: req.body?.horaPreferida || "10:00",
    lugarId: resolucionLugar.lugarId,
  };
  const resultado = await parsearSolicitudConResiliencia(solicitud);
  res.json({ ok: true, necesitaAclaracion: false, data: { ...resultado, solicitud: { ...resultado.solicitud, lugarId: resolucionLugar.lugarId } } });
});

toolsRouter.get("/disponibilidad", (req: Request, res: Response) => {
  const { negocioId, lugarId, servicio, franjaHora, franjaFecha } = req.query;
  const solicitud: SolicitudEstructurada = {
    nombreUsuario: "cliente", intencion: "agendar", servicio: typeof servicio === "string" ? servicio : "",
    franjaHora: (franjaHora as any) || "sin_especificar", franjaFecha: (franjaFecha as any) || "sin_especificar",
    fechaPreferida: "2026-12-10", horaPreferida: "10:00",
    lugarId: typeof lugarId === "string" && lugarId.length > 0 ? lugarId : undefined,
  };
  const pool = typeof negocioId === "string" ? horariosMock.filter((h) => h.negocioId === negocioId) : horariosMock;
  const disponibles = filtrarDisponibilidad(pool, negociosMock, solicitud, obtenerEstadoCitas());
  res.json({ ok: true, horarios: disponibles, mejor: elegirMejorHorario(disponibles) });
});

toolsRouter.post("/acciones", (req: Request, res: Response) => {
  const { accion, citas = [], ...payload } = req.body || {};
  switch (accion) {
    case "reservar": return res.json({ ok: true, citas: reservarCita(citas, payload.usuario, payload.horario) });
    case "cancelar": return res.json({ ok: true, citas: cancelarCita(citas, payload.citaId) });
    case "consultar": return res.json({ ok: true, citas: consultarCitas(citas, payload.usuario, payload.filtro) });
    case "modificar": return res.json({ ok: true, citas: modificarCita(citas, payload.citaId, payload.nuevoHorario) });
    default: return res.status(400).json({ ok: false, error: "Acción no reconocida" });
  }
});
