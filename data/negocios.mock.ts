import type { Negocio, Horario } from "../src/types";

export const negociosMock: Negocio[] = [
  {
    id: "n1",
    nombre: "Salón Bella Vista",
    servicios: [{ id: "s1", nombre: "Corte de cabello", duracionMinutos: 30 }],
  },
  {
    id: "local-12",
    nombre: "Barbería El Filo",
    servicios: [
      { id: "s1", nombre: "Corte clásico", duracionMinutos: 30 },
      { id: "s2", nombre: "Corte + barba", duracionMinutos: 45 },
    ],
  },
  {
    id: "local-14",
    nombre: "Salón Lúmina",
    servicios: [
      { id: "sl1", nombre: "Corte y peinado", duracionMinutos: 45 },
      { id: "sl2", nombre: "Manicura spa", duracionMinutos: 40 },
    ],
  },
  {
    id: "local-09",
    nombre: "Café Rincón",
    servicios: [
      { id: "cr1", nombre: "Mesa para 2", duracionMinutos: 60 },
      { id: "cr2", nombre: "Mesa terraza", duracionMinutos: 60 },
    ],
  },
  {
    id: "local-10",
    nombre: "Clínica Sonrisa",
    servicios: [{ id: "cs1", nombre: "Limpieza dental", duracionMinutos: 40 }],
  },
  {
    id: "local-21",
    nombre: "Barbería Norte",
    servicios: [
      { id: "bn1", nombre: "Corte degradado", duracionMinutos: 35 },
      { id: "bn2", nombre: "Perfilado de barba", duracionMinutos: 25 },
    ],
  },
  {
    id: "local-22",
    nombre: "Bistro Norte",
    servicios: [
      { id: "bi1", nombre: "Mesa ejecutiva", duracionMinutos: 60 },
      { id: "bi2", nombre: "Brunch para 2", duracionMinutos: 60 },
    ],
  },
  {
    id: "local-23",
    nombre: "Spa Aura",
    servicios: [
      { id: "sa1", nombre: "Masaje relajante", duracionMinutos: 50 },
      { id: "sa2", nombre: "Limpieza facial", duracionMinutos: 40 },
    ],
  },
  {
    id: "local-31",
    nombre: "Estética Gala",
    servicios: [
      { id: "eg1", nombre: "Tinte y mechas", duracionMinutos: 90 },
      { id: "eg2", nombre: "Peinado social", duracionMinutos: 45 },
    ],
  },
  {
    id: "local-32",
    nombre: "Trattoria Sur",
    servicios: [
      { id: "ts1", nombre: "Cena romántica", duracionMinutos: 90 },
      { id: "ts2", nombre: "Mesa familiar", duracionMinutos: 90 },
    ],
  },
  {
    id: "local-33",
    nombre: "Taller Express",
    servicios: [
      { id: "te1", nombre: "Cambio de aceite", duracionMinutos: 40 },
      { id: "te2", nombre: "Revisión general", duracionMinutos: 60 },
    ],
  },
];

export const horariosMock: Horario[] = [
  { id: "h-n1-1", lugarId: "plaza-central", localId: "n1", negocioId: "n1", servicioId: "s1", fecha: "2026-09-11", hora: "10:00", disponible: true },
  { id: "h-n1-2", lugarId: "plaza-central", localId: "n1", negocioId: "n1", servicioId: "s1", fecha: "2026-09-11", hora: "16:30", disponible: true },
  { id: "h-12-1", lugarId: "plaza-central", localId: "local-12", negocioId: "local-12", servicioId: "s1", fecha: "2026-12-10", hora: "10:00", disponible: true },
  { id: "h-12-2", lugarId: "plaza-central", localId: "local-12", negocioId: "local-12", servicioId: "s2", fecha: "2026-12-10", hora: "16:00", disponible: true },
  { id: "h-14-1", lugarId: "plaza-central", localId: "local-14", negocioId: "local-14", servicioId: "sl1", fecha: "2026-12-10", hora: "11:00", disponible: true },
  { id: "h-09-1", lugarId: "plaza-central", localId: "local-09", negocioId: "local-09", servicioId: "cr1", fecha: "2026-12-10", hora: "14:00", disponible: true },
  { id: "h-10-1", lugarId: "plaza-central", localId: "local-10", negocioId: "local-10", servicioId: "cs1", fecha: "2026-12-10", hora: "09:30", disponible: true },
  { id: "h-21-1", lugarId: "plaza-norte", localId: "local-21", negocioId: "local-21", servicioId: "bn1", fecha: "2026-12-10", hora: "10:30", disponible: true },
  { id: "h-21-2", lugarId: "plaza-norte", localId: "local-21", negocioId: "local-21", servicioId: "bn2", fecha: "2026-12-10", hora: "17:00", disponible: true },
  { id: "h-22-1", lugarId: "plaza-norte", localId: "local-22", negocioId: "local-22", servicioId: "bi1", fecha: "2026-12-10", hora: "13:30", disponible: true },
  { id: "h-23-1", lugarId: "plaza-norte", localId: "local-23", negocioId: "local-23", servicioId: "sa1", fecha: "2026-12-10", hora: "15:00", disponible: true },
  { id: "h-31-1", lugarId: "galeria-sur", localId: "local-31", negocioId: "local-31", servicioId: "eg1", fecha: "2026-12-10", hora: "11:30", disponible: true },
  { id: "h-32-1", lugarId: "galeria-sur", localId: "local-32", negocioId: "local-32", servicioId: "ts1", fecha: "2026-12-10", hora: "19:30", disponible: true },
  { id: "h-33-1", lugarId: "galeria-sur", localId: "local-33", negocioId: "local-33", servicioId: "te1", fecha: "2026-12-10", hora: "09:00", disponible: true },
];
