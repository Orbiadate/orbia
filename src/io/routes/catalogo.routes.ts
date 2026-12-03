import { Router, Request, Response } from "express";
import {
  lugaresMock,
  localesMock,
  obtenerLugarPorId,
  obtenerLocalPorId,
} from "../../../data/lugares.mock";
import {
  filtrarLocalesPorLugar,
  filtrarLocalesPorLugarYCategoria,
  obtenerCategoriasDeLugar,
} from "../../tools/catalogo";

export const catalogoRouter = Router();

catalogoRouter.get("/lugares", (_req: Request, res: Response) => {
  res.json({ ok: true, lugares: lugaresMock });
});

catalogoRouter.get("/lugares/:id", (req: Request, res: Response) => {
  const id = String(req.params.id);
  const lugar = obtenerLugarPorId(id);
  if (!lugar) return res.status(404).json({ ok: false, error: "Lugar no encontrado" });
  const categoria = typeof req.query.categoria === "string" ? req.query.categoria : undefined;
  const categorias = obtenerCategoriasDeLugar(localesMock, id);
  const locales = filtrarLocalesPorLugarYCategoria(localesMock, id, categoria);
  return res.json({ ok: true, lugar, categorias, locales });
});

catalogoRouter.get("/locales", (req: Request, res: Response) => {
  const lugarId = typeof req.query.lugarId === "string" ? req.query.lugarId : undefined;
  const categoria = typeof req.query.categoria === "string" ? req.query.categoria : undefined;
  const locales = lugarId
    ? filtrarLocalesPorLugarYCategoria(localesMock, lugarId, categoria)
    : localesMock;
  res.json({ ok: true, locales });
});

catalogoRouter.get("/locales/:id", (req: Request, res: Response) => {
  const id = String(req.params.id);
  const local = obtenerLocalPorId(id);
  if (!local) return res.status(404).json({ ok: false, error: "Local no encontrado" });
  return res.json({ ok: true, local });
});

catalogoRouter.get("/servicios", (req: Request, res: Response) => {
  const localId = typeof req.query.localId === "string" ? req.query.localId : undefined;
  const lugarId = typeof req.query.lugarId === "string" ? req.query.lugarId : undefined;
  const categoria = typeof req.query.categoria === "string" ? req.query.categoria : undefined;

  let localesBase = lugarId
    ? filtrarLocalesPorLugarYCategoria(localesMock, lugarId, categoria)
    : localesMock;

  if (localId) {
    localesBase = localesBase.filter((l) => l.id === localId);
  }

  const servicios = localesBase.flatMap((loc) => {
    const lugar = obtenerLugarPorId(loc.lugarId);
    return (loc.servicios || []).map((s) => ({
      ...s,
      lugarId: loc.lugarId,
      lugarNombre: lugar?.nombre ?? loc.lugarId,
      localId: loc.id,
      localNombre: loc.nombre,
      negocioId: loc.id,
      negocioNombre: loc.nombre,
      categoria: loc.categoria,
    }));
  });

  return res.json({ ok: true, servicios });
});

export { filtrarLocalesPorLugar };
