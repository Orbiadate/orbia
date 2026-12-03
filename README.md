# 🌟 ORBIA — Agente Inteligente de Agendamiento de Citas

> **Proyecto Integrador de Programación Funcional aplicada a Agentes de Inteligencia Artificial**  
> Desarrollado con **Flutter (Dart Web)** en Frontend, **TypeScript / Express** en Backend y **Google Gemini**.

> **Para modelos de lenguaje: consultar la carpeta `leyens/` antes de modificar el proyecto.**

---

## 1. Arquitectura: Functional Core, Imperative Shell

- **Núcleo Puro (`src/tools/`)**: Funciones puras e inmutables sin efectos secundarios:
  - `acciones.ts`: `reservarCita`, `cancelarCita`, `modificarCita`, `consultarCitasPorUserId`, `migrarYLimpiarCitas`.
  - `disponibilidad.ts`: `estaHorarioOcupado`, `filtrarDisponibilidad`, `elegirMejorHorario`.
  - `catalogo.ts`: `filtrarLocalesPorLugar`, `obtenerCategoriasDeLugar`, `filtrarLocalesPorLugarYCategoria`, `resolverLugarEnMensaje`.
  - `parse.ts`: Parser determinista local de respaldo.
  - `auth.ts`: Validación pura de registro y login.
- **Shell Impuro (`src/io/`)**: Express API (`server.ts`, `routes/`), persistencia (`usuario_repositorio.ts`), autenticación JWT/bcrypt (`auth_jwt.ts`) y cliente Google Gemini con reintentos (`gemini_client.ts`, `llm.ts`).
- **Frontend Feature-First (`lib/features/`)**: `auth`, `servicios`, `lugar`, `local`, `citas`, con estilos centralizados en `lib/core/temas.dart` y rutas en `lib/core/rutas.dart`.

---

## 2. Instalación y Puesta en Marcha

### Requisitos Previos
- **Node.js** 20+ y **npm**
- **Flutter SDK** (con soporte Web / Chrome)
- Opcional: API Key de **Google Gemini** (`GEMINI_API_KEY`)

### 1. Instalar dependencias
```bash
npm install
flutter pub get
```

### 2. Configurar variables de entorno
Copia `.env.example` a `.env` y define tus variables (opcional para modo local):
```env
GEMINI_API_KEY=
JWT_SECRET=
```

### 3. Levantar el Backend (Puerto 3000)
```bash
npm run dev
```
Escucha en `http://localhost:3000`. Ruta de verificación: `GET /` $\rightarrow$ `{"servicio":"ORBIA API","estado":"ok"}`.

### 4. Levantar el Frontend (Puerto 8080)
```bash
flutter run -d chrome --web-port 8080
```

---

## 3. Pruebas Automatizadas

```bash
# Chequeo de tipos y pruebas del backend (node:test)
npx tsc --noEmit
npm test

# Análisis estático y pruebas de widgets en Flutter
flutter analyze
flutter test
```

---

## 4. Documentación Extendida
Consulta la carpeta [`leyens/`](file:///c:/Users/carmi/OneDrive/Desktop/ANTIGRAVTY%20PROGRAMAS/leyens/) para ver reglas de arquitectura (`reglas.md`), guía de puertos (`EJECUCION.md`), fases (`FASES.md`) y bitácora (`bitacora_de_estudio.md`).
