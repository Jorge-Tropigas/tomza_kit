class PrinterBlocConfig {
  static const double paperWidthInches = 3.0;
  static const int optimalDpi = 203;

  static const int maxDotsWidth = 576;
  static const int marginDots = 16;
  static const int printableDotsWidth = maxDotsWidth - (marginDots * 2);

  static const int maxDotsWidth2Inch = 384;
  static const int marginDots2Inch = 8;
  static const int printableDotsWidth2Inch =
      maxDotsWidth2Inch - (marginDots2Inch * 2);

  static const List<double> supportedPaperWidthsInches = <double>[2.0, 3.0];

  static final Map<double, int> _printableDotsByWidth = <double, int>{
    2.0: printableDotsWidth2Inch,
    3.0: printableDotsWidth,
  };

  static int dotsForPaperWidth(double widthInches, {int dpi = optimalDpi}) {
    final int? known = _printableDotsByWidth[widthInches];
    if (known != null) return known;
    return (widthInches * dpi).round();
  }

  static double scaleFactorForWidth(
    double targetWidthInches, {
    double baseWidthInches = 3.0,
  }) {
    if (targetWidthInches >= baseWidthInches) return 1.0;

    final int baseDots = dotsForPaperWidth(baseWidthInches);
    final int targetDots = dotsForPaperWidth(targetWidthInches);

    return targetDots / baseDots;
  }

  /// Bluetooth name substrings (uppercased) of printer models known to take
  /// 2" (58mm) paper rather than the 3" default. Extend as new narrow-format
  /// models are supported.
  static const List<String> narrowPaperModelHints = <String>['R200'];

  /// Bluetooth name substrings (uppercased) of the printer models offered for
  /// 3" (80mm) documents.
  static const List<String> widePaperModelHints = <String>['R310'];

  /// Whether [upperName] contains [hint] not glued to other digits, so "R200"
  /// matches "SPP-R200III" but not a different model such as "SRP-R2000".
  static bool _nameHasHint(String upperName, String hint) =>
      RegExp('(?<![0-9])${RegExp.escape(hint)}(?![0-9])').hasMatch(upperName);

  /// Best-effort paper width guess from a paired device's Bluetooth name,
  /// e.g. a Bixolon SPP-R200III reports itself as a 2" printer. Returns null
  /// when the model isn't recognized, so callers can fall back to
  /// [paperWidthInches].
  static double? detectPaperWidthInchesFromName(String name) {
    final String upper = name.toUpperCase();
    for (final String hint in narrowPaperModelHints) {
      if (_nameHasHint(upper, hint)) return 2.0;
    }
    return null;
  }

  /// Model hints of the printers offered for documents of [widthInches]
  /// (2" -> SPP-R200III, 3" -> SPP-R310). Null for any other width, in which
  /// case no filtering applies.
  static List<String>? compatibleModelHintsForPaperWidth(double widthInches) {
    if (widthInches == 2.0) return narrowPaperModelHints;
    if (widthInches == 3.0) return widePaperModelHints;
    return null;
  }

  /// Whether a paired device named [name] is offered for documents of
  /// [widthInches]. Widths without a model list accept every device.
  static bool isCompatibleWithPaperWidth(String name, double widthInches) {
    final List<String>? hints = compatibleModelHintsForPaperWidth(widthInches);
    if (hints == null) return true;
    final String upper = name.toUpperCase();
    return hints.any((String hint) => _nameHasHint(upper, hint));
  }
}
