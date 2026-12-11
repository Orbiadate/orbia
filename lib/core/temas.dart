import 'package:flutter/material.dart';

/// Centralización absoluta de estilos de ORBIA (paleta, tipografía y ThemeData).
/// Ninguna pantalla o widget define colores sueltos; todo se lee de aquí o Theme.of(context).
class AppTemas {
  AppTemas._();

  // Paleta oficial ORBIA (basada en README y prototipo UX)
  static const Color primario = Color(0xFF6366F1);
  static const Color primarioOscuro = Color(0xFF4F46E5);
  static const Color acento = Color(0xFFA78BFA);

  static const Color fondo = Color(0xFF0B0F19);
  static const Color fondoSecundario = Color(0xFF0D1424);
  static const Color superficie = Color(0xFF131A2A);
  static const Color superficieAlt = Color(0xFF1B2438);
  static const Color borde = Color(0xFF1E293B);

  static const Color textoClaro = Color(0xFFF1F5F9);
  static const Color textoSecundario = Color(0xFF94A3B8);
  static const Color textoAtenuado = Color(0xFF64748B);

  static const Color exito = Color(0xFF4ADE80);
  static const Color exitoFondo = Color(0x3815803D);
  static const Color error = Color(0xFFF87171);
  static const Color errorFondo = Color(0x38DC2626);
  static const Color advertencia = Color(0xFFFBBF24);

  // Dimensiones y espaciados estándar
  static const double espaciadoXs = 6.0;
  static const double espaciadoSm = 8.0;
  static const double espaciadoMd = 16.0;
  static const double espaciadoLg = 24.0;
  static const double espaciadoXl = 32.0;

  static const double radioSm = 10.0;
  static const double radioMd = 14.0;
  static const double radioLg = 18.0;
  static const double radioPill = 999.0;

  static const double alturaBoton = 48.0;

  static const LinearGradient gradientePrimario = LinearGradient(
    colors: [primario, acento],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient gradienteFondo = LinearGradient(
    colors: [Color(0xFF1B2050), fondo],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static ThemeData get temaOscuro {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: fondo,
      colorScheme: const ColorScheme.dark(
        primary: primario,
        secondary: acento,
        surface: superficie,
        error: error,
        onPrimary: textoClaro,
        onSecondary: textoClaro,
        onSurface: textoClaro,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(color: textoClaro, fontSize: 22, fontWeight: FontWeight.w800),
        iconTheme: IconThemeData(color: textoClaro),
      ),
      cardTheme: CardThemeData(
        color: superficie,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radioLg),
          side: const BorderSide(color: borde, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: superficieAlt,
        contentPadding: const EdgeInsets.symmetric(horizontal: espaciadoMd, vertical: espaciadoSm),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioMd),
          borderSide: const BorderSide(color: borde),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioMd),
          borderSide: const BorderSide(color: borde),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioMd),
          borderSide: const BorderSide(color: primario, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioMd),
          borderSide: const BorderSide(color: error),
        ),
        hintStyle: const TextStyle(color: textoAtenuado, fontSize: 14),
        labelStyle: const TextStyle(color: textoSecundario, fontSize: 13, fontWeight: FontWeight.w600),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primario,
          foregroundColor: textoClaro,
          minimumSize: const Size.fromHeight(alturaBoton),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radioMd)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textoClaro,
          side: const BorderSide(color: borde),
          minimumSize: const Size.fromHeight(alturaBoton),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radioMd)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: superficieAlt,
        selectedColor: primario,
        labelStyle: const TextStyle(color: textoClaro, fontSize: 13, fontWeight: FontWeight.w600),
        side: const BorderSide(color: borde),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radioPill)),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: textoClaro, letterSpacing: -0.5),
        titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: textoClaro),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: textoClaro),
        titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textoSecundario),
        bodyLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: textoClaro),
        bodyMedium: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: textoSecundario),
        bodySmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: textoAtenuado),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: fondoSecundario,
        indicatorColor: primario.withValues(alpha: 0.2),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textoClaro),
        ),
      ),
    );
  }
}
