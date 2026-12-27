# Pendientes de ORBIA

## Fase 5 — Chat de IA (pausado temporalmente)
- **Estado:** Desactivado con la bandera única `chatIaActivo = false` en `lib/core/rutas.dart` (código conservado sin borrar).
- **Problema observado en pruebas manuales:** El chat entraba en bucle al escribir variantes de lugar/local (por ejemplo `"la terraza"`, `"terraza sanfernando"`) sin distinguir correctamente lugar vs. local ni mostrar las opciones seleccionables en pantalla.
- **Avance parcial guardado:** Se agregó `src/core/coincidencia_ia.ts`, `opcionesLocal` en `POST /api/tools/chat-reserva` y chips/prevención de repetición en `ChatController` / `ChatView`.
- **Pendiente antes de reactivar:** Validar flujo completo en navegador con el backend encendido (`chatIaActivo = true`) para confirmar que la selección de lugar/local y opciones funciona sin bucles de punta a punta.
