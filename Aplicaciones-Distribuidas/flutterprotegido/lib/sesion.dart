import 'dart:async';

String tokenGlobal = "";
String expiracionGlobal = "";
Timer? _timerSesion;

DateTime? parsearExpiracion(String expiracion) {
  final directo = DateTime.tryParse(expiracion);
  if (directo != null) {
    return directo;
  }
  final recortado = expiracion.replaceFirstMapped(
    RegExp(r"\.(\d{6})\d+"),
    (match) => ".${match[1]}",
  );
  return DateTime.tryParse(recortado);
}

Duration esperaHastaExpiracion(String expiracion, DateTime ahora) {
  final fecha = parsearExpiracion(expiracion);
  if (fecha == null) {
    return Duration.zero;
  }
  final restante = fecha.difference(ahora);
  if (restante.isNegative) {
    return Duration.zero;
  }
  return restante;
}

void cancelarCierreAutomatico() {
  _timerSesion?.cancel();
  _timerSesion = null;
}

void limpiarSesion() {
  tokenGlobal = "";
  expiracionGlobal = "";
  cancelarCierreAutomatico();
}

void programarCierreAutomatico(void Function() alExpirar) {
  cancelarCierreAutomatico();
  final espera = esperaHastaExpiracion(expiracionGlobal, DateTime.now());
  _timerSesion = Timer(espera, alExpirar);
}
