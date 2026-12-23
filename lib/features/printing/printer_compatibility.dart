import 'printer_bloc_config.dart';

/// Describes which paper widths a printer can physically feed, derived from
/// its Bluetooth name.
///
/// The model knowledge lives in [PrinterBlocConfig.narrowPaperModelHints] /
/// [PrinterBlocConfig.detectPaperWidthInchesFromName]; this class only turns
/// it into rules.
///
/// Rules:
/// * **Recognised narrow (2") model** (e.g. Bixolon SPP-R200III): only 2"
///   is supported. A 3" job is blocked ([paperWidthError] != null) instead of
///   being scaled or truncated.
/// * **Unknown model** (including empty/odd names): any width is allowed
///   (today's behavior) but [isVerified] is false so the UI can warn.
class PrinterCompatibility {
  const PrinterCompatibility._({
    required this.deviceName,
    required this.isKnownModel,
    required this.supportedPaperWidthsInches,
    required this.recommendedPaperWidthInches,
  });

  /// Builds the compatibility profile for a Bluetooth [deviceName].
  /// Never throws; empty or unusual names yield an unknown-model profile.
  factory PrinterCompatibility.forDeviceName(String deviceName) {
    final double? detected = PrinterBlocConfig.detectPaperWidthInchesFromName(
      deviceName,
    );
    if (detected == null) {
      return PrinterCompatibility._(
        deviceName: deviceName,
        isKnownModel: false,
        supportedPaperWidthsInches:
            PrinterBlocConfig.supportedPaperWidthsInches,
        recommendedPaperWidthInches: null,
      );
    }
    return PrinterCompatibility._(
      deviceName: deviceName,
      isKnownModel: true,
      supportedPaperWidthsInches: <double>[detected],
      recommendedPaperWidthInches: detected,
    );
  }

  final String deviceName;

  /// True when the name matches a model listed in
  /// [PrinterBlocConfig.narrowPaperModelHints].
  final bool isKnownModel;

  /// Widths (inches) the printer can feed. For unknown models this is every
  /// width in [PrinterBlocConfig.supportedPaperWidthsInches].
  final List<double> supportedPaperWidthsInches;

  /// Width the printer should use; null when the model is unknown.
  final double? recommendedPaperWidthInches;

  /// False when the model is not recognised, so its compatibility could not
  /// be verified and the UI should show a warning.
  bool get isVerified => isKnownModel;

  /// Whether a job at [widthInches] may be sent. Unknown models accept any
  /// width (unverified); known models only their supported widths.
  bool supportsPaperWidth(double widthInches) =>
      !isKnownModel || supportedPaperWidthsInches.contains(widthInches);

  /// Spanish error message when [widthInches] is blocked, or null if allowed.
  String? paperWidthError(double widthInches) {
    if (supportsPaperWidth(widthInches)) return null;
    final String supported = supportedPaperWidthsInches.map(_label).join(' o ');
    return 'La impresora "$deviceName" solo admite papel de $supported; '
        'no se puede imprimir en papel de ${_label(widthInches)}.';
  }

  /// Spanish warning for unverified (unknown) models, null for known ones.
  String? get unverifiedWarning => isKnownModel
      ? null
      : 'No se pudo verificar la compatibilidad de papel de '
            '"$deviceName". Confirme que el ancho de papel es correcto.';

  static String _label(double w) =>
      '${w == w.roundToDouble() ? w.toInt() : w} pulgadas';
}
