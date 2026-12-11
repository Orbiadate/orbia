import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/temas.dart';
import '../../core/widgets/orbia_boton.dart';
import '../../core/widgets/orbia_campo_texto.dart';
import '../../core/widgets/orbia_tarjeta.dart';
import 'estado_sesion.dart';

/// Pantalla de Iniciar Sesión de ORBIA usando componentes y tema centralizados.
class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _correoCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _ocultarPass = true;

  @override
  void dispose() {
    _correoCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _enviarLogin() async {
    estadoSesion.limpiarError();
    if (!_formKey.currentState!.validate()) return;

    final exito = await estadoSesion.iniciarSesion(_correoCtrl.text.trim(), _passCtrl.text);
    if (exito && mounted) context.go('/inicio');
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTemas.gradienteFondo),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTemas.espaciadoLg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: OrbiaTarjeta(
                padding: const EdgeInsets.all(AppTemas.espaciadoLg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.lock_person_outlined, size: 48, color: AppTemas.primario),
                      const SizedBox(height: AppTemas.espaciadoSm),
                      Text('Iniciar sesión', style: tema.textTheme.titleLarge, textAlign: TextAlign.center),
                      const SizedBox(height: AppTemas.espaciadoXs),
                      Text(
                        'Reserva tu mesa en segundos en Colima',
                        style: tema.textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppTemas.espaciadoLg),
                      AnimatedBuilder(
                        animation: estadoSesion,
                        builder: (context, _) {
                          final err = estadoSesion.error;
                          if (err == null) return const SizedBox.shrink();
                          return Container(
                            margin: const EdgeInsets.only(bottom: AppTemas.espaciadoMd),
                            padding: const EdgeInsets.all(AppTemas.espaciadoSm),
                            decoration: BoxDecoration(
                              color: AppTemas.errorFondo,
                              borderRadius: BorderRadius.circular(AppTemas.radioSm),
                              border: Border.all(color: AppTemas.error),
                            ),
                            child: Text(
                              err,
                              style: tema.textTheme.bodyMedium?.copyWith(color: AppTemas.error),
                              textAlign: TextAlign.center,
                            ),
                          );
                        },
                      ),
                      OrbiaCampoTexto(
                        controller: _correoCtrl,
                        etiqueta: 'Correo electrónico',
                        hint: 'nombre@correo.com',
                        icono: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          final val = (v ?? '').trim();
                          if (val.isEmpty) return 'Ingresa tu correo electrónico';
                          if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(val)) {
                            return 'El formato del correo no es válido';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppTemas.espaciadoMd),
                      OrbiaCampoTexto(
                        controller: _passCtrl,
                        etiqueta: 'Contraseña',
                        icono: Icons.lock_outline,
                        obscureText: _ocultarPass,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _ocultarPass ? Icons.visibility_off : Icons.visibility,
                            color: AppTemas.textoSecundario,
                          ),
                          onPressed: () => setState(() => _ocultarPass = !_ocultarPass),
                        ),
                        validator: (v) {
                          final val = v ?? '';
                          if (val.isEmpty) return 'Ingresa tu contraseña';
                          if (val.length < 8) return 'Debe tener al menos 8 caracteres';
                          return null;
                        },
                      ),
                      const SizedBox(height: AppTemas.espaciadoLg),
                      AnimatedBuilder(
                        animation: estadoSesion,
                        builder: (context, _) => OrbiaBoton(
                          texto: 'Ingresar',
                          cargando: estadoSesion.cargando,
                          onPressed: _enviarLogin,
                        ),
                      ),
                      const SizedBox(height: AppTemas.espaciadoSm),
                      TextButton(
                        onPressed: () {
                          estadoSesion.limpiarError();
                          context.go('/registro');
                        },
                        child: const Text('¿No tienes cuenta? Crear cuenta'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
