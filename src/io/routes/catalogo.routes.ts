import { Router, Request, Response } from "express";
import {
  listarLugaresDb,
  buscarLugarDb,
  listarLocalesDb,
  buscarLocalDb,
  listarServiciosDb,
  buscarServicioEnLocalDb,
} from "../catalogo_repositorio";
import { listarCitasLocalFecha } from "../citas_repositorio";
import {
  filtrarLocalesPorLugarYCategoria,
  obtenerCategoriasDeLugar,
} from "../../tools/catalogo";
import { calcularHorariosLibres } from "../../tools/horarios_puros";

export const catalogoRouter = Router();

function obtenerAhoraLocal(): { fecha: string; hora: string } {
  const ahora = new Date();
  const y = ahora.getFullYear();
  const m = String(ahora.getMonth() + 1).padStart(2, "0");
  const d = String(ahora.getDate()).padStart(2, "0");
  const hh = String(ahora.getHours()).padStart(2, "0");
  const mm = String(ahora.getMinutes()).padStart(2, "0");
  return { fecha: `${y}-${m}-${d}`, hora: `${hh}:${mm}` };
}

catalogoRouter.get("/lugares", (_req: Request, res: Response) => {
  res.json({ ok: true, lugares: listarLugaresDb() });
});

catalogoRouter.get("/lugares/:id", (req: Request, res: Response) => {
  const id = String(req.params.id);
  const lugar = buscarLugarDb(id);
  if (!lugar) return res.status(404).json({ ok: false, error: "Lugar no encontrado" });
  const localesDb = listarLocalesDb();
  const categoria = typeof req.query.categoria === "string" ? req.query.categoria : undefined;
  const categorias = obtenerCategoriasDeLugar(localesDb, id);
  const locales = filtrarLocalesPorLugarYCategoria(localesDb, id, categoria);
  return res.json({ ok: true, lugar, categorias, locales });
});

catalogoRouter.get("/locales", (req: Request, res: Response) => {
  const lugarId = typeof req.query.lugarId === "string" ? req.query.lugarId : undefined;
  const categoria = typeof req.query.categoria === "string" ? req.query.categoria : undefined;
  const localesDb = listarLocalesDb();
  const locales = lugarId
    ? filtrarLocalesPorLugarYCategoria(localesDb, lugarId, categoria)
    : localesDb;
  res.json({ ok: true, locales });
});

catalogoRouter.get("/locales/:id", (req: Request, res: Response) => {
  const id = String(req.params.id);
  const local = buscarLocalDb(id);
  if (!local) return res.status(404).json({ ok: false, error: "Local no encontrado" });
  return res.json({ ok: true, local });
});

catalogoRouter.get("/servicios", (req: Request, res: Response) => {
  const localId = typeof req.query.localId === "string" ? req.query.localId : undefined;
  const lugarId = typeof req.query.lugarId === "string" ? req.query.lugarId : undefined;
  const categoria = typeof req.query.categoria === "string" ? req.query.categoria : undefined;

  let servicios = listarServiciosDb();
  if (lugarId) servicios = servicios.filter((s) => s.lugarId === lugarId);
  if (localId) servicios = servicios.filter((s) => s.localId === localId);
  if (categoria && categoria.toLowerCase() !== "todas") {
    servicios = servicios.filter((s) => s.categoria.toLowerCase() === categoria.toLowerCase());
  }
  return res.json({ ok: true, servicios });
});

catalogoRouter.get("/disponibilidad", (req: Request, res: Response) => {
  const localId = String(req.query.localId || "");
  const servicioId = String(req.query.servicioId || "");
  const fecha = String(req.query.fecha || "");
  if (!localId || !servicioId || !fecha) {
    return res.status(400).json({ ok: false, error: "Se requieren localId, servicioId y fecha" });
  }
  const local = buscarLocalDb(localId);
  const servicio = buscarServicioEnLocalDb(servicioId, localId);
  if (!local || !servicio) {
    return res.status(404).json({ ok: false, error: "Local o servicio no encontrado" });
  }
  const ahora = obtenerAhoraLocal();
  const citas = listarCitasLocalFecha(localId, fecha);
  const horarios = calcularHorariosLibres({
    fecha,
    horaApertura: local.horaApertura,
    horaCierre: local.horaCierre,
    duracionMinutos: servicio.duracionMinutos,
    citasLocalFecha: citas,
    ahoraFecha: ahora.fecha,
    ahoraHora: ahora.hora,
  });
  return res.json({ ok: true, localId, servicioId, fecha, duracionMinutos: servicio.duracionMinutos, horarios });
});
