import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_flutter/domain/product.dart';
import 'package:app_flutter/ui/product_widgets.dart';

Product product([String? url]) => Product.fromJson({
  'id': 1,
  'name': 'Producto con foto',
  'price': '10.00',
  'stock': 1,
  'image_url': url,
  'description': null,
  'is_active': true,
});

void main() {
  testWidgets('sin URL muestra texto y ningún icono de producto', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: ProductImage(product: product())),
    );
    expect(find.text('Sin imagen'), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('renderiza la imagen indicada por ImageUrl de la API', (
    tester,
  ) async {
    const url = 'https://catalog.example/images/product.png';
    final recorder = ui.PictureRecorder();
    Canvas(
      recorder,
    ).drawRect(const Rect.fromLTWH(0, 0, 4, 4), Paint()..color = Colors.amber);
    final picture = recorder.endRecording();
    final image = await tester.runAsync(() => picture.toImage(4, 4));
    picture.dispose();
    PaintingBinding.instance.imageCache.putIfAbsent(
      const NetworkImage(url),
      () =>
          OneFrameImageStreamCompleter(Future.value(ImageInfo(image: image!))),
    );
    await tester.pumpWidget(
      MaterialApp(home: ProductImage(product: product(url))),
    );
    await tester.pumpAndSettle();
    expect(
      (tester.widget<Image>(find.byType(Image)).image as NetworkImage).url,
      url,
    );
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
    expect(find.text('Sin imagen'), findsNothing);
    expect(find.byType(Icon), findsNothing);
    await tester.pumpWidget(const SizedBox());
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  });

  testWidgets('una URL fallida muestra No disponible sin iconos', (
    tester,
  ) async {
    // Flutter's test HTTP client returns 400; no real server is contacted.
    await tester.pumpWidget(
      MaterialApp(
        home: ProductImage(
          product: product('https://catalog.example/missing.png'),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pumpAndSettle();
    expect(find.text('No disponible'), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
