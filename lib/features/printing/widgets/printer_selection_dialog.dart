import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../printer_device.dart';

/// Dialog to pick a compatible paired Bluetooth printer.
///
/// It is built from plain data (getters + an optional [Listenable]) so it can
/// refresh when the list changes (e.g. after "Actualizar") without depending
/// on a concrete bloc. Pops with the chosen [PrinterDevice], or with null when
/// closed. Colors come from the active theme; the required paper width is
/// shown as read-only information and cannot be changed here.
class PrinterSelectionDialog extends StatelessWidget {
  const PrinterSelectionDialog({
    super.key,
    required this.devices,
    this.selected,
    this.requiredPaperWidthInches,
    this.isBusy,
    this.listenable,
    this.onSearchAgain,
    this.onClose,
  });

  /// Devices to offer (already filtered by the caller). Re-read on every
  /// [listenable] notification.
  final List<PrinterDevice> Function() devices;

  /// Currently selected printer (marked in the list).
  final PrinterDevice? selected;

  /// Paper width (inches) required by the document; displayed read-only.
  final double? requiredPaperWidthInches;

  /// Whether a discovery is running (shows a progress indicator).
  final bool Function()? isBusy;

  /// Notifies when [devices]/[isBusy] change (typically the bloc).
  final Listenable? listenable;

  /// Called by "Actualizar". When null the button is hidden.
  final Future<void> Function()? onSearchAgain;

  /// Called by "Cerrar" instead of popping with null, when provided.
  final VoidCallback? onClose;

  /// Shows the dialog and returns the chosen printer (null when dismissed).
  static Future<PrinterDevice?> show(
    BuildContext context, {
    required List<PrinterDevice> Function() devices,
    PrinterDevice? selected,
    double? requiredPaperWidthInches,
    bool Function()? isBusy,
    Listenable? listenable,
    Future<void> Function()? onSearchAgain,
  }) {
    return showDialog<PrinterDevice?>(
      context: context,
      builder: (BuildContext ctx) => PrinterSelectionDialog(
        devices: devices,
        selected: selected,
        requiredPaperWidthInches: requiredPaperWidthInches,
        isBusy: isBusy,
        listenable: listenable,
        onSearchAgain: onSearchAgain,
      ),
    );
  }

  static const Listenable _never = _NeverListenable();

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Dialog(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: ListenableBuilder(
          listenable: listenable ?? _never,
          builder: (BuildContext context, Widget? _) {
            final List<PrinterDevice> list = devices();
            final bool busy = isBusy?.call() ?? false;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Header + list scroll together so nothing overflows on small
                // heights or with large text.
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _Header(requiredPaperWidthInches),
                        if (busy)
                          LinearProgressIndicator(
                            minHeight: 2,
                            color: scheme.primary,
                            backgroundColor: scheme.outlineVariant,
                          ),
                        if (list.isEmpty)
                          _EmptyState(
                            busy: busy,
                            requiredPaperWidthInches: requiredPaperWidthInches,
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                for (final PrinterDevice d in list)
                                  _DeviceTile(
                                    device: d,
                                    isSelected: selected == d,
                                    onTap: () => Navigator.pop(context, d),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 4,
                    children: <Widget>[
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          foregroundColor: scheme.onSurfaceVariant,
                        ),
                        onPressed: onClose ?? () => Navigator.pop(context),
                        child: Text(
                          'Cerrar',
                          style: GoogleFonts.gabarito(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (onSearchAgain != null)
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            foregroundColor: scheme.primary,
                          ),
                          onPressed: busy ? null : () => onSearchAgain!(),
                          icon: const Icon(Icons.refresh_rounded, size: 20),
                          label: Text(
                            'Actualizar',
                            style: GoogleFonts.gabarito(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NeverListenable extends Listenable {
  const _NeverListenable();

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}

String _inches(double w) => w == w.roundToDouble() ? '${w.toInt()}' : '$w';

/// Model offered for each supported paper width (display only).
String? _modelLabel(double? widthInches) {
  if (widthInches == 2.0) return 'SPP-R200III';
  if (widthInches == 3.0) return 'SPP-R310';
  return null;
}

class _Header extends StatelessWidget {
  const _Header(this.requiredPaperWidthInches);

  final double? requiredPaperWidthInches;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final double? width = requiredPaperWidthInches;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Column(
        children: <Widget>[
          ExcludeSemantics(
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.print_outlined, color: scheme.primary),
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(
              'Seleccionar impresora',
              textAlign: TextAlign.center,
              style: GoogleFonts.gabarito(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
          if (width != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'Papel requerido: ${_inches(width)} pulgadas',
              key: const ValueKey<String>('printer_required_paper'),
              textAlign: TextAlign.center,
              style: GoogleFonts.gabarito(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.busy,
    required this.requiredPaperWidthInches,
  });

  final bool busy;
  final double? requiredPaperWidthInches;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String? model = _modelLabel(requiredPaperWidthInches);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (busy)
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 3),
            )
          else
            ExcludeSemantics(
              child: Icon(
                Icons.print_disabled_outlined,
                size: 40,
                color: scheme.outline,
              ),
            ),
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Text(
              busy
                  ? 'Buscando impresoras...'
                  : 'No se encontraron impresoras compatibles',
              textAlign: TextAlign.center,
              style: GoogleFonts.gabarito(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
          if (!busy && model != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'Empareje una impresora BIXOLON $model desde los ajustes de '
              'Bluetooth.',
              textAlign: TextAlign.center,
              style: GoogleFonts.gabarito(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({
    required this.device,
    required this.isSelected,
    required this.onTap,
  });

  final PrinterDevice device;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${device.name}, ${device.id}'
          '${isSelected ? ', seleccionada' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: isSelected
            ? scheme.primary.withValues(alpha: 0.08)
            : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.print_outlined,
                      size: 20,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          device.name,
                          style: GoogleFonts.gabarito(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: scheme.onSurface,
                          ),
                        ),
                        Text(
                          device.id,
                          style: GoogleFonts.gabarito(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected) ...<Widget>[
                    const SizedBox(width: 8),
                    Icon(
                      Icons.check_circle_rounded,
                      color: scheme.primary,
                      size: 22,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
