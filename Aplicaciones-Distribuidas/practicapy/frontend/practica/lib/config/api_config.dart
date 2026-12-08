import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  // El emulador de Android accede al host local a través de 10.0.2.2.
  static String get baseUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000';
    }
    return 'http://localhost:5000';
  }

  static const String productsPath = '/api/products';
}
