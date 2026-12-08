import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_flutter/ui/theme.dart';

double contrast(Color foreground, Color background) {
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();
  return a > b ? (a + .05) / (b + .05) : (b + .05) / (a + .05);
}

void main() {
  test('texto de la paleta alcanza contraste WCAG AA 4.5:1', () {
    for (final pair in [
      (AppColors.ink, AppColors.background),
      (AppColors.muted, AppColors.background),
      (AppColors.muted, AppColors.subtle),
      (AppColors.primary, AppColors.selected),
      (Colors.white, AppColors.primary),
      (AppColors.green, AppColors.successSurface),
      (AppColors.ink, AppColors.warningSurface),
      (AppColors.burgundy, Colors.white),
    ]) {
      expect(
        contrast(pair.$1, pair.$2),
        greaterThanOrEqualTo(4.5),
        reason: '${pair.$1} sobre ${pair.$2}',
      );
    }
  });
  test('contornos de controles y foco alcanzan contraste 3:1', () {
    expect(
      contrast(AppColors.controlBorder, Colors.white),
      greaterThanOrEqualTo(3),
    );
    expect(contrast(AppColors.primary, Colors.white), greaterThanOrEqualTo(3));
  });
}
