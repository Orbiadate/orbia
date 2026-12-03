export interface BarberoMock {
  id: string;
  nombre: string;
  inicial: string;
  esEspecial?: boolean;
}

export interface ServicioMock {
  id: string;
  nombre: string;
  duracion: string;
  duracionMinutos: number;
  precio: number;
}

export interface LocalMock {
  id: string;
  nombre: string;
  tipo: string;
  numeroLocal: string;
  lugarId: string;
  categoria: "Barbería" | "Belleza" | "Comida" | "Salud" | "Servicios";
  estado?: string;
  badge?: string;
  servicios?: ServicioMock[];
  barberos?: BarberoMock[];
}

export interface PlanoCasillaMock {
  numero: string;
  activo?: boolean;
  localId?: string;
}

export interface LugarMock {
  id: string;
  nombre: string;
  subtitulo: string;
  planoTitulo?: string;
  planoCasillas?: PlanoCasillaMock[];
  localesIds: string[];
}

export const lugaresMock: LugarMock[] = [
  {
    id: "plaza-central",
    nombre: "Plaza Central",
    subtitulo: "Centro comercial y servicios",
    localesIds: ["local-12", "local-14", "local-09", "local-10"],
  },
  {
    id: "plaza-norte",
    nombre: "Plaza Norte",
    subtitulo: "Zona ejecutiva y bienestar",
    localesIds: ["local-21", "local-22", "local-23"],
  },
  {
    id: "galeria-sur",
    nombre: "Galería Sur",
    subtitulo: "Gastronomía, estilo y taller",
    localesIds: ["local-31", "local-32", "local-33"],
  },
];

export const localesMock: LocalMock[] = [
  {
    id: "local-12",
    nombre: "Barbería El Filo",
    tipo: "Barbería",
    numeroLocal: "12",
    lugarId: "plaza-central",
    categoria: "Barbería",
    estado: "Abierto hoy",
    servicios: [
      { id: "s1", nombre: "Corte clásico", duracion: "30 min", duracionMinutos: 30, precio: 150 },
      { id: "s2", nombre: "Corte + barba", duracion: "45 min", duracionMinutos: 45, precio: 220 },
    ],
  },
  {
    id: "local-14",
    nombre: "Salón Lúmina",
    tipo: "Belleza",
    numeroLocal: "14",
    lugarId: "plaza-central",
    categoria: "Belleza",
    estado: "Abierto hoy",
    servicios: [
      { id: "sl1", nombre: "Corte y peinado", duracion: "45 min", duracionMinutos: 45, precio: 250 },
      { id: "sl2", nombre: "Manicura spa", duracion: "40 min", duracionMinutos: 40, precio: 180 },
    ],
  },
  {
    id: "local-09",
    nombre: "Café Rincón",
    tipo: "Comida",
    numeroLocal: "09",
    lugarId: "plaza-central",
    categoria: "Comida",
    estado: "Abierto hoy",
    servicios: [
      { id: "cr1", nombre: "Mesa para 2", duracion: "60 min", duracionMinutos: 60, precio: 0 },
      { id: "cr2", nombre: "Mesa terraza", duracion: "60 min", duracionMinutos: 60, precio: 0 },
    ],
  },
  {
    id: "local-10",
    nombre: "Clínica Sonrisa",
    tipo: "Salud",
    numeroLocal: "10",
    lugarId: "plaza-central",
    categoria: "Salud",
    estado: "Abierto hoy",
    servicios: [
      { id: "cs1", nombre: "Limpieza dental", duracion: "40 min", duracionMinutos: 40, precio: 350 },
    ],
  },
  {
    id: "local-21",
    nombre: "Barbería Norte",
    tipo: "Barbería",
    numeroLocal: "21",
    lugarId: "plaza-norte",
    categoria: "Barbería",
    estado: "Abierto hoy",
    servicios: [
      { id: "bn1", nombre: "Corte degradado", duracion: "35 min", duracionMinutos: 35, precio: 170 },
      { id: "bn2", nombre: "Perfilado de barba", duracion: "25 min", duracionMinutos: 25, precio: 130 },
    ],
  },
  {
    id: "local-22",
    nombre: "Bistro Norte",
    tipo: "Comida",
    numeroLocal: "22",
    lugarId: "plaza-norte",
    categoria: "Comida",
    estado: "Abierto hoy",
    servicios: [
      { id: "bi1", nombre: "Mesa ejecutiva", duracion: "60 min", duracionMinutos: 60, precio: 0 },
      { id: "bi2", nombre: "Brunch para 2", duracion: "60 min", duracionMinutos: 60, precio: 0 },
    ],
  },
  {
    id: "local-23",
    nombre: "Spa Aura",
    tipo: "Belleza",
    numeroLocal: "23",
    lugarId: "plaza-norte",
    categoria: "Belleza",
    estado: "Abierto hoy",
    servicios: [
      { id: "sa1", nombre: "Masaje relajante", duracion: "50 min", duracionMinutos: 50, precio: 420 },
      { id: "sa2", nombre: "Limpieza facial", duracion: "40 min", duracionMinutos: 40, precio: 300 },
    ],
  },
  {
    id: "local-31",
    nombre: "Estética Gala",
    tipo: "Belleza",
    numeroLocal: "31",
    lugarId: "galeria-sur",
    categoria: "Belleza",
    estado: "Abierto hoy",
    servicios: [
      { id: "eg1", nombre: "Tinte y mechas", duracion: "90 min", duracionMinutos: 90, precio: 650 },
      { id: "eg2", nombre: "Peinado social", duracion: "45 min", duracionMinutos: 45, precio: 280 },
    ],
  },
  {
    id: "local-32",
    nombre: "Trattoria Sur",
    tipo: "Comida",
    numeroLocal: "32",
    lugarId: "galeria-sur",
    categoria: "Comida",
    estado: "Abierto hoy",
    servicios: [
      { id: "ts1", nombre: "Cena romántica", duracion: "90 min", duracionMinutos: 90, precio: 0 },
      { id: "ts2", nombre: "Mesa familiar", duracion: "90 min", duracionMinutos: 90, precio: 0 },
    ],
  },
  {
    id: "local-33",
    nombre: "Taller Express",
    tipo: "Servicios",
    numeroLocal: "33",
    lugarId: "galeria-sur",
    categoria: "Servicios",
    estado: "Abierto hoy",
    servicios: [
      { id: "te1", nombre: "Cambio de aceite", duracion: "40 min", duracionMinutos: 40, precio: 450 },
      { id: "te2", nombre: "Revisión general", duracion: "60 min", duracionMinutos: 60, precio: 350 },
    ],
  },
];

export function obtenerLugarPorId(id: string): LugarMock | undefined {
  return lugaresMock.find((l) => l.id === id);
}

export function obtenerLocalesDeLugar(lugarId: string): LocalMock[] {
  return localesMock.filter((loc) => loc.lugarId === lugarId);
}

export function obtenerLocalPorId(id: string): LocalMock | undefined {
  return localesMock.find((loc) => loc.id === id);
}
