import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/temas.dart';
import '../../core/widgets/orbia_boton.dart';
import '../../core/widgets/orbia_campo_texto.dart';
import '../../core/widgets/orbia_tarjeta.dart';
import 'estado_sesion.dart';

/// Pantalla de Crear Cuenta de ORBIA usando componentes y tema centralizados.
class RegistroView extends StatefulWidget {
  const RegistroView({super.key});

  @override
  State<RegistroView> createState() => _RegistroViewState();
}

class _RegistroViewState extends State<RegistroView> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _correoCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confCtrl = TextEditingController();
  bool _ocultarPass = true;
  bool _ocultarConf = true;

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _correoCtrl.dispose();
    _passCtrl.dispose();
    _confCtrl.dispose();
    super.dispose();
  }

  Future<void> _enviarRegistro() async {
    estadoSesion.limpiarError();
    if (!_formKey.currentState!.validate()) return;

    final exito = await estadoSesion.registrar(
      nombre: _nombreCtrl.text.trim(),
      correo: _correoCtrl.text.trim(),
      contrasena: _passCtrl.text,
      confirmacion: _confCtrl.text,
    );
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
                      const Icon(Icons.person_add_alt_1_outlined, size: 44, color: AppTemas.primario),
                      const SizedBox(height: AppTemas.espaciadoSm),
                      Text('Crear cuenta', style: tema.textTheme.titleLarge, textAlign: TextAlign.center),
                      const SizedBox(height: AppTemas.espaciadoXs),
                      Text('Empieza con tu cuenta limpia en ORBIA', style: tema.textTheme.bodyMedium, textAlign: TextAlign.center),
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
                            child: Text(err, style: tema.textTheme.bodyMedium?.copyWith(color: AppTemas.error), textAlign: TextAlign.center),
                          );
                        },
                      ),
                      OrbiaCampoTexto(
                        controller: _nombreCtrl,
                        etiqueta: 'Nombre completo',
                        icono: Icons.badge_outlined,
                        validator: (v) => (v ?? '').trim().isEmpty ? 'Ingresa tu nombre completo' : null,
                      ),
                      const SizedBox(height: AppTemas.espaciadoMd),
                      OrbiaCampoTexto(
                        controller: _correoCtrl,
                        etiqueta: 'Correo electrónico',
                        hint: 'nombre@correo.com',
                        icono: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          final val = (v ?? '').trim();
                          if (val.isEmpty) return 'Ingresa tu correo electrónico';
                          if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(val)) return 'El formato del correo no es válido';
                          return null;
                        },
                      ),
                      const SizedBox(height: AppTemas.espaciadoMd),
                      OrbiaCampoTexto(
                        controller: _passCtrl,
                        etiqueta: 'Contraseña (mín. 8 caracteres)',
                        icono: Icons.lock_outline,
                        obscureText: _ocultarPass,
                        suffixIcon: IconButton(
                          icon: Icon(_ocultarPass ? Icons.visibility_off : Icons.visibility, color: AppTemas.textoSecundario),
                          onPressed: () => setState(() => _ocultarPass = !_ocultarPass),
                        ),
                        validator: (v) => (v ?? '').length < 8 ? 'La contraseña debe tener al menos 8 caracteres' : null,
                      ),
                      const SizedBox(height: AppTemas.espaciadoMd),
                      OrbiaCampoTexto(
                        controller: _confCtrl,
                        etiqueta: 'Confirmar contraseña',
                        icono: Icons.lock_reset_outlined,
                        obscureText: _ocultarConf,
                        suffixIcon: IconButton(
                          icon: Icon(_ocultarConf ? Icons.visibility_off : Icons.visibility, color: AppTemas.textoSecundario),
                          onPressed: () => setState(() => _ocultarConf = !_ocultarConf),
                        ),
                        validator: (v) => v != _passCtrl.text ? 'Las contraseñas no coinciden' : null,
                      ),
                      const SizedBox(height: AppTemas.espaciadoLg),
                      AnimatedBuilder(
                        animation: estadoSesion,
                        builder: (context, _) => OrbiaBoton(
                          texto: 'Crear cuenta',
                          cargando: estadoSesion.cargando,
                          onPressed: _enviarRegistro,
                        ),
                      ),
                      const SizedBox(height: AppTemas.espaciadoSm),
                      TextButton(
                        onPressed: () {
                          estadoSesion.limpiarError();
                          context.go('/login');
                        },
                        child: const Text('¿Ya tienes cuenta? Inicia sesión'),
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
