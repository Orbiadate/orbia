import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'widgets/shell_scaffold.dart';
import '../features/auth/estado_sesion.dart';
import '../features/auth/login.dart';
import '../features/auth/registro.dart';
import '../features/auth/cuenta.dart';
import '../features/servicios/servicios.dart';
import '../features/reservas/reservas.dart';
import '../features/reservas/reservar_manual.dart';
import '../features/reservas/confirmacion_reserva.dart';
import '../features/local/local.dart';
import '../features/lugar/lugar.dart';
import '../features/chat/chat_view.dart';

/// Bandera única para habilitar/ocultar el acceso al chat de IA.
const bool chatIaActivo = false;

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Sistema declarativo de rutas de ORBIA con protección reactiva de sesión (Fase 2).
class AppRutas {
  AppRutas._();

  static const String inicio = '/inicio';
  static const String reservas = '/reservas';
  static const String reservar = '/reservar';
  static const String confirmarReserva = '/confirmar-reserva';
  static const String cuenta = '/cuenta';
  static const String login = '/login';
  static const String registro = '/registro';
  static const String local = '/local';
  static const String lugar = '/lugar';
  static const String chat = '/chat';

  static final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: inicio,
    refreshListenable: estadoSesion,
    redirect: (context, state) {
      final autenticado = estadoSesion.estaAutenticado;
      final loc = state.matchedLocation;
      final esRutaPublica = loc == login || loc == registro;

      if (!autenticado && !esRutaPublica) return login;
      if (autenticado && esRutaPublica) return inicio;
      if (!chatIaActivo && loc == chat) return inicio;
      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: inicio,
                name: 'inicio',
                builder: (context, state) => const ServiciosView(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: reservas,
                name: 'reservas',
                builder: (context, state) => const ReservasView(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: cuenta,
                name: 'cuenta',
                builder: (context, state) => const CuentaView(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: login,
        name: 'login',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const LoginView(),
      ),
      GoRoute(
        path: registro,
        name: 'registro',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const RegistroView(),
      ),
      GoRoute(
        path: local,
        name: 'local',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => LocalView(localId: state.uri.queryParameters['id']),
      ),
      GoRoute(
        path: lugar,
        name: 'lugar',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const LugarView(),
      ),
      GoRoute(
        path: reservar,
        name: 'reservar',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final q = state.uri.queryParameters;
          return ReservarManualView(
            localId: q['localId'],
            personasInicial: int.tryParse(q['personas'] ?? ''),
            fechaInicial: q['fecha'],
            horaInicial: q['hora'],
          );
        },
      ),
      GoRoute(
        path: chat,
        name: 'chat',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ChatView(),
      ),
      GoRoute(
        path: confirmarReserva,
        name: 'confirmarReserva',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ConfirmacionReservaView(datos: state.extra as DatosConfirmacionReserva),
      ),
    ],
  );
}
