// Sistema visual del laboratorio: blanco y negro, minimalista. Esquinas poco redondeadas (sobrias, modernas).
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Radios: tarjetas 10, campos y botones 8, etiquetas 6.
class Esq {
  static const tarjeta = 10.0;
  static const campo = 8.0;
  static const boton = 8.0;
  static const etiqueta = 6.0;
}

class Paleta {
  const Paleta({
    required this.papel, required this.tinta, required this.suave, required this.linea,
    required this.superficie, required this.peligro, required this.peligroFondo, required this.ok, required this.okFondo,
  });
  final Color papel, tinta, suave, linea, superficie, peligro, peligroFondo, ok, okFondo;

  static const claro = Paleta(
    papel: Color(0xFFFFFFFF), tinta: Color(0xFF0A0A0A), suave: Color(0xFF6B6B6B), linea: Color(0xFFE7E7E7),
    superficie: Color(0xFFF6F6F6), peligro: Color(0xFFB42318), peligroFondo: Color(0xFFFEF3F2),
    ok: Color(0xFF067647), okFondo: Color(0xFFECFDF3),
  );
  static const oscuro = Paleta(
    papel: Color(0xFF0B0B0B), tinta: Color(0xFFF5F5F5), suave: Color(0xFFA3A3A3), linea: Color(0xFF262626),
    superficie: Color(0xFF151515), peligro: Color(0xFFF97066), peligroFondo: Color(0xFF2A1210),
    ok: Color(0xFF47CD89), okFondo: Color(0xFF0D2418),
  );

  static Paleta de(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? oscuro : claro;
}

ThemeData construirTema(Brightness brillo) {
  final p = brillo == Brightness.dark ? Paleta.oscuro : Paleta.claro;
  final base = ThemeData(brightness: brillo, useMaterial3: true);
  final texto = GoogleFonts.interTextTheme(base.textTheme).apply(bodyColor: p.tinta, displayColor: p.tinta);
  return base.copyWith(
    scaffoldBackgroundColor: p.papel,
    colorScheme: ColorScheme(
      brightness: brillo, primary: p.tinta, onPrimary: p.papel, secondary: p.suave, onSecondary: p.papel,
      error: p.peligro, onError: p.papel, surface: p.papel, onSurface: p.tinta,
    ),
    textTheme: texto,
    dividerColor: p.linea,
    appBarTheme: AppBarTheme(backgroundColor: p.papel, foregroundColor: p.tinta, elevation: 0, scrolledUnderElevation: 0),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: p.papel,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(Esq.campo), borderSide: BorderSide(color: p.linea)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Esq.campo), borderSide: BorderSide(color: p.linea)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Esq.campo), borderSide: BorderSide(color: p.tinta, width: 2)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Esq.campo), borderSide: BorderSide(color: p.peligro)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Esq.campo), borderSide: BorderSide(color: p.peligro, width: 2)),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.tinta : Colors.transparent),
      checkColor: WidgetStatePropertyAll(p.papel),
      side: BorderSide(color: p.suave, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    radioTheme: RadioThemeData(fillColor: WidgetStatePropertyAll(p.tinta)),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.tinta, contentTextStyle: TextStyle(color: p.papel),
      behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Esq.campo)),
    ),
  );
}

/// Titulos en serif elegante.
TextStyle serif(double tamano, {Color? color, double alto = 1.1}) =>
    GoogleFonts.instrumentSerif(fontSize: tamano, height: alto, color: color, letterSpacing: -0.3);
