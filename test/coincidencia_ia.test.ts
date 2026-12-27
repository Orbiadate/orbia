import test from "node:test";
import assert from "node:assert/strict";
import { resolverCoincidenciaLugarYLocal } from "../src/core/coincidencia_ia";
import { validarBorradorIA, type BorradorReservaIA, type CatalogoLocalMinimo, type CatalogoLugarMinimo } from "../src/core/reserva_ia";

const LUGARES: CatalogoLugarMinimo[] = [
  { id: "terraza-san-fernando", nombre: "Terraza de San Fernando" },
  { id: "apple-colima", nombre: "Apple" },
  { id: "unico-lugar", nombre: "Bistro Único" },
];

const LOCALES: CatalogoLocalMinimo[] = [
  { id: "loc-tsf-1", lugarId: "terraza-san-fernando", nombre: "Terraza de San Fernando · Cocina Central", horaApertura: "13:00", horaCierre: "22:00" },
  { id: "loc-tsf-2", lugarId: "terraza-san-fernando", nombre: "Café Jardín San Fernando", horaApertura: "08:00", horaCierre: "16:00" },
  { id: "loc-tsf-3", lugarId: "terraza-san-fernando", nombre: "El Filo Barber Club", horaApertura: "10:00", horaCierre: "20:00" },
  { id: "loc-uni-1", lugarId: "unico-lugar", nombre: "Bistro Único Salón", horaApertura: "12:00", horaCierre: "22:00" },
];

test("Coincidencia pura: distingue lugar vs local, ignora acentos/mayúsculas/espacios y auto-selecciona lugar con 1 local", () => {
  // Lugar con 1 solo local -> lo selecciona automáticamente
  const unico = resolverCoincidenciaLugarYLocal({ mensaje: "bistro unico", lugares: LUGARES, locales: LOCALES });
  assert.equal(unico.lugarId, "unico-lugar");
  assert.equal(unico.localId, "loc-uni-1");

  // Nombres cortos sin acentos ni espacios -> "cafe jardin", "sanfernando"
  const jardin = resolverCoincidenciaLugarYLocal({ mensaje: "cafe jardin", lugarActualId: "terraza-san-fernando", lugares: LUGARES, locales: LOCALES });
  assert.equal(jardin.localId, "loc-tsf-2");

  // Si coinciden varios ("sanfernando"), devuelve opciones para preguntar cuál
  const varios = resolverCoincidenciaLugarYLocal({ mensaje: "sanfernando", lugarActualId: "terraza-san-fernando", lugares: LUGARES, locales: LOCALES });
  assert.equal(varios.localId, undefined);
  assert.equal(varios.opcionesLocal.length, 2);
});

test("Conversación exacta de 3 turnos: conserva lugarId, personas, fecha y hora, y entrega opcionesLocal", () => {
  let borrador: BorradorReservaIA = {};
  const turnos = [
    { msg: "Mesa para 6 mañana a las 8pm en la Terraza", cruda: { lugarId: "terraza-san-fernando", localId: null, personas: 6, fecha: "2026-12-27", hora: "20:00" } },
    { msg: "la terraza", cruda: { lugarId: "terraza-san-fernando", localId: null, personas: 6, fecha: "2026-12-27", hora: "20:00" } },
    { msg: "terraza sanfernando", cruda: { lugarId: "terraza-san-fernando", localId: null, personas: 6, fecha: "2026-12-27", hora: "20:00" } },
  ];

  for (const t of turnos) {
    const val = validarBorradorIA({
      cruda: t.cruda,
      previo: borrador,
      mensajeUsuario: t.msg,
      lugares: LUGARES,
      locales: LOCALES,
      ahoraFecha: "2026-12-26",
      ahoraHora: "20:50",
    });
    assert.equal(val.borrador.lugarId, "terraza-san-fernando");
    assert.equal(val.borrador.personas, 6);
    assert.equal(val.borrador.fecha, "2026-12-27");
    assert.equal(val.borrador.hora, "20:00");
    assert.ok((val.opcionesLocal?.length ?? 0) >= 2);
    borrador = val.borrador;
  }
});
