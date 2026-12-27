import fs from "node:fs";
import path from "node:path";
import type { SolicitudUsuario, SolicitudEstructurada, FranjaFecha, FranjaHora, IntencionUsuario } from "../types";
import { parsearSolicitudLocal } from "../tools/parse";
import { consultarModeloConReintentos, obtenerModelosConfigurados } from "./gemini_client";
import {
  sanitizarMensajeSinPII,
  obtenerAhoraMexicoCity,
  validarBorradorIA,
  type BorradorReservaIA,
  type CatalogoLocalMinimo,
  type CatalogoLugarMinimo,
  type RespuestaCrudaIA,
  type ResultadoValidacionIA,
} from "../core/reserva_ia";

export interface LLMOutput {
  nombreUsuario: string;
  intencion?: IntencionUsuario;
  servicio: string;
  franjaFecha: FranjaFecha;
  franjaHora: FranjaHora;
}

export { obtenerModelosConfigurados };

export interface ProveedorIA {
  completar(systemPrompt: string, userPrompt: string, timeoutMs: number): Promise<{ texto: string; tokensUsados: number }>;
}

class GeminiProveedorIA implements ProveedorIA {
  async completar(systemPrompt: string, userPrompt: string, timeoutMs: number): Promise<{ texto: string; tokensUsados: number }> {
    const apiKey = process.env.GEMINI_API_KEY;
    if (!apiKey) throw new Error("GEMINI_API_KEY no configurada");
    const modelo = (process.env.GEMINI_MODEL || "gemini-3.5-flash-lite").trim();
    const res = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${modelo}:generateContent`, {
      method: "POST",
      headers: { "Content-Type": "application/json", "x-goog-api-key": apiKey },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: systemPrompt }] },
        contents: [{ role: "user", parts: [{ text: userPrompt }] }],
        generationConfig: { responseMimeType: "application/json" },
      }),
      signal: AbortSignal.timeout(timeoutMs),
    });
    if (!res.ok) {
      const detalle = await res.text().catch(() => "");
      throw new Error(`Error HTTP ${res.status} (${modelo}): ${detalle.slice(0, 200)}`);
    }
    const data = (await res.json()) as {
      candidates?: { content?: { parts?: { text?: string }[] } }[];
      usageMetadata?: { totalTokenCount?: number };
    };
    const texto = data.candidates?.[0]?.content?.parts?.[0]?.text || "";
    const tokensUsados = data.usageMetadata?.totalTokenCount ?? 0;
    return { texto, tokensUsados };
  }
}

let proveedorActual: ProveedorIA = new GeminiProveedorIA();
export function configurarProveedorIA(proveedor: ProveedorIA): void {
  proveedorActual = proveedor;
}

function registrarTokensIA(fecha: string, conversacionId: string, tokensUsados: number, reservaId?: string): void {
  try {
    const ruta = process.env.TOKENS_LOG_PATH || path.resolve(__dirname, "../../data/tokens_ia.log");
    const dir = path.dirname(ruta);
    if (!fs.existsSync(dir)) fs.mkdirSync(dir, { recursive: true });
    const linea = JSON.stringify({ fecha, conversacionId, reservaId: reservaId ?? null, tokensUsados });
    fs.appendFileSync(ruta, `${linea}\n`, "utf-8");
  } catch {
    // No bloquear flujo por error de log
  }
}

function validarYExtraerJSON<T>(rawText: string): T | null {
  try {
    const jsonMatch = rawText.match(/\{[\s\S]*\}/);
    const parsed = JSON.parse(jsonMatch ? jsonMatch[0] : rawText);
    return typeof parsed === "object" && parsed !== null ? (parsed as T) : null;
  } catch {
    return null;
  }
}

export async function interpretarReservaConIA(params: {
  mensaje: string;
  borradorPrevio: BorradorReservaIA;
  lugares: readonly CatalogoLugarMinimo[];
  locales: readonly CatalogoLocalMinimo[];
  conversacionId: string;
  ahora?: Date;
  proveedor?: ProveedorIA;
}): Promise<{ ok: true; validacion: ResultadoValidacionIA; tokensUsados: number } | { ok: false; error: string }> {
  const ahoraMC = obtenerAhoraMexicoCity(params.ahora);
  const mensajeLimpio = sanitizarMensajeSinPII(params.mensaje);
  const catResumen = params.locales.map((l) => `${l.id} (${l.nombre}, lugar:${l.lugarId}, ${l.horaApertura}-${l.horaCierre})`).join("; ");
  const lugResumen = params.lugares.map((l) => `${l.id} (${l.nombre})`).join("; ");

  const systemPrompt = `Extrae entidades de reserva de mesa en Colima.
Fecha actual America/Mexico_City: ${ahoraMC.fecha}, hora actual: ${ahoraMC.hora}.
Lugares válidos: ${lugResumen}.
Locales válidos: ${catResumen}.
Responde SOLO JSON válido: {"lugarId":string|null,"localId":string|null,"personas":number|null,"fecha":"YYYY-MM-DD"|null,"hora":"HH:MM"|null,"horaAmbigua":boolean,"opcionesHora":string[]|null}.
Si falta un dato o es ambiguo (ej. "a las 8" sin am/pm), deja null o marca horaAmbigua=true. Nunca inventes IDs.`;

  const userPrompt = `Borrador actual: ${JSON.stringify(params.borradorPrevio)}\nSolicitud: "${mensajeLimpio}"`;
  try {
    const prov = params.proveedor ?? proveedorActual;
    const { texto, tokensUsados } = await prov.completar(systemPrompt, userPrompt, 10000);
    registrarTokensIA(ahoraMC.fecha, params.conversacionId, tokensUsados);

    const cruda = validarYExtraerJSON<RespuestaCrudaIA>(texto);
    if (!cruda) return { ok: false, error: "La IA devolvió una respuesta mal formada." };

    const validacion = validarBorradorIA({
      cruda,
      previo: params.borradorPrevio,
      mensajeUsuario: mensajeLimpio,
      lugares: params.lugares,
      locales: params.locales,
      ahoraFecha: ahoraMC.fecha,
      ahoraHora: ahoraMC.hora,
    });
    return { ok: true, validacion, tokensUsados };
  } catch (err) {
    console.error("[IA] Error del proveedor:", (err as Error).message);
    return { ok: false, error: "El asistente no está disponible, puedes reservar manualmente" };
  }
}

export async function parsearSolicitudConResiliencia(
  solicitud: SolicitudUsuario
): Promise<{ solicitud: SolicitudEstructurada; modo: "llm" | "local" }> {
  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) return { solicitud: parsearSolicitudLocal(solicitud, true), modo: "local" };

  const systemPrompt = `Extrae entidades de citas en JSON: {"nombreUsuario":string,"intencion":"agendar"|"cancelar"|"modificar"|"consultar","servicio":string,"franjaFecha":"hoy"|"manana"|"esta_semana"|"sin_especificar","franjaHora":"manana"|"tarde"|"noche"|"sin_especificar"}`;
  const userContent = `Usuario: ${solicitud.nombreUsuario}\nMensaje: "${solicitud.mensajeOriginal || solicitud.servicio || ""}"`;
  for (const modelo of obtenerModelosConfigurados()) {
    const res = await consultarModeloConReintentos(modelo, apiKey, systemPrompt, userContent);
    if (!res.ok) { if (res.esNoReintentable) break; continue; }
    const textPart = res.data.candidates?.[0]?.content?.parts?.[0]?.text;
    const parsed = textPart ? validarYExtraerJSON<Partial<LLMOutput>>(textPart) : null;
    if (!parsed || !parsed.servicio) continue;
    return {
      solicitud: {
        nombreUsuario: parsed.nombreUsuario || solicitud.nombreUsuario,
        intencion: parsed.intencion || "agendar",
        servicio: parsed.servicio,
        franjaFecha: parsed.franjaFecha || "sin_especificar",
        franjaHora: parsed.franjaHora || "sin_especificar",
        fechaPreferida: solicitud.fechaPreferida || "2026-11-15",
        horaPreferida: solicitud.horaPreferida || "10:00",
        modoLocal: false,
      },
      modo: "llm",
    };
  }
  return { solicitud: parsearSolicitudLocal(solicitud, true), modo: "local" };
}

export async function parsearSolicitudConLLM(solicitud: SolicitudUsuario): Promise<SolicitudEstructurada> {
  return (await parsearSolicitudConResiliencia(solicitud)).solicitud;
}
