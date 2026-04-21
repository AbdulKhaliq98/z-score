// This file runs ONLY on Web

// ignore: avoid_web_libraries_in_flutter
import 'dart:html';
import 'dart:ui_web'; // ✅ IMPORTANT NEW IMPORT

void registerRecaptcha() {
  platformViewRegistry.registerViewFactory(
    'recaptcha',
        (int viewId) {
      final div = DivElement()..id = 'recaptcha-container';
      return div;
    },
  );
}