import 'package:flutter_test/flutter_test.dart';
import 'package:tomza_kit/tomza_kit.dart';

void main() {
  group('model name matching', () {
    test('R200 matches only when not glued to other digits', () {
      expect(
        PrinterBlocConfig.detectPaperWidthInchesFromName('SPP-R200III'),
        2.0,
      );
      expect(
        PrinterBlocConfig.detectPaperWidthInchesFromName('bixolon r200'),
        2.0,
      );
      expect(
        PrinterBlocConfig.detectPaperWidthInchesFromName('SRP-R2000'),
        isNull,
      );
      expect(
        PrinterBlocConfig.detectPaperWidthInchesFromName('PR2000'),
        isNull,
      );
      expect(PrinterBlocConfig.detectPaperWidthInchesFromName('1R200'), isNull);
    });
  });

  group('PrinterCompatibility', () {
    test('known 2" model blocks 3" with a Spanish message', () {
      final c = PrinterCompatibility.forDeviceName('SPP-R200III');
      expect(c.isKnownModel, isTrue);
      expect(c.isVerified, isTrue);
      expect(c.supportsPaperWidth(3.0), isFalse);
      expect(
        c.paperWidthError(3.0),
        contains('solo admite papel de 2 pulgadas'),
      );
      expect(c.paperWidthError(3.0), contains('SPP-R200III'));
    });

    test('known 2" model allows 2" and recommends it', () {
      final c = PrinterCompatibility.forDeviceName('SPP-R200III');
      expect(c.supportsPaperWidth(2.0), isTrue);
      expect(c.paperWidthError(2.0), isNull);
      expect(c.supportedPaperWidthsInches, <double>[2.0]);
      expect(c.recommendedPaperWidthInches, 2.0);
      expect(c.unverifiedWarning, isNull);
    });

    test('unknown model allows both widths and is flagged unverified', () {
      final c = PrinterCompatibility.forDeviceName('Generic BT Printer');
      expect(c.isKnownModel, isFalse);
      expect(c.isVerified, isFalse);
      expect(c.supportsPaperWidth(2.0), isTrue);
      expect(c.supportsPaperWidth(3.0), isTrue);
      expect(c.paperWidthError(3.0), isNull);
      expect(
        c.supportedPaperWidthsInches,
        PrinterBlocConfig.supportedPaperWidthsInches,
      );
      expect(c.recommendedPaperWidthInches, isNull);
      expect(c.unverifiedWarning, isNotNull);
    });

    test('empty and odd names do not throw', () {
      for (final name in <String>['', '   ', '\u{1F5A8}', 'R2', '\n\t']) {
        final c = PrinterCompatibility.forDeviceName(name);
        expect(c.isKnownModel, isFalse);
        expect(c.supportsPaperWidth(3.0), isTrue);
      }
    });

    test('matching is case-insensitive', () {
      expect(
        PrinterCompatibility.forDeviceName('spp-r200iii').isKnownModel,
        isTrue,
      );
      expect(
        PrinterCompatibility.forDeviceName('Bixolon r200').isKnownModel,
        isTrue,
      );
    });
  });

  group('PrinterBlocConfig width helpers', () {
    test('detectPaperWidthInchesFromName', () {
      expect(
        PrinterBlocConfig.detectPaperWidthInchesFromName('SPP-R200III'),
        2.0,
      );
      expect(
        PrinterBlocConfig.detectPaperWidthInchesFromName('SPP-R310'),
        isNull,
      );
      expect(PrinterBlocConfig.detectPaperWidthInchesFromName(''), isNull);
    });

    test('dotsForPaperWidth', () {
      expect(
        PrinterBlocConfig.dotsForPaperWidth(2.0),
        PrinterBlocConfig.printableDotsWidth2Inch,
      );
      expect(
        PrinterBlocConfig.dotsForPaperWidth(3.0),
        PrinterBlocConfig.printableDotsWidth,
      );
      expect(PrinterBlocConfig.dotsForPaperWidth(4.0, dpi: 200), 800);
    });

    test('scaleFactorForWidth', () {
      expect(PrinterBlocConfig.scaleFactorForWidth(3.0), 1.0);
      expect(PrinterBlocConfig.scaleFactorForWidth(4.0), 1.0);
      expect(
        PrinterBlocConfig.scaleFactorForWidth(2.0),
        PrinterBlocConfig.printableDotsWidth2Inch /
            PrinterBlocConfig.printableDotsWidth,
      );
    });
  });
}
