import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Every weight the app uses must load from assets/fonts with downloading switched off,
/// as it is in main(). A missing or misnamed file makes pendingFonts throw.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('Fraunces and Inter load from the bundled files', () async {
    for (final weight in [FontWeight.w400, FontWeight.w500, FontWeight.w600]) {
      GoogleFonts.fraunces(fontWeight: weight);
    }
    for (final weight in [FontWeight.w400, FontWeight.w500, FontWeight.w600, FontWeight.w700, FontWeight.w800]) {
      GoogleFonts.inter(fontWeight: weight);
    }
    await expectLater(GoogleFonts.pendingFonts(), completes);
  });
}
