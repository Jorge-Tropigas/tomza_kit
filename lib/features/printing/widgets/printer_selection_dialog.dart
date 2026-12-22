import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../printer_compatibility.dart';
import '../printer_device.dart';

/// Dialog to pick a paired Bluetooth printer.
///
/// It is built from plain data (getters + an optional [Listenable]) so it can
/// refresh when the list changes (e.g. after "BUSCAR DE NUEVO") without
/// depending on a concrete bloc. Pops with the chosen [PrinterDevice], or
/// with null when closed.
class PrinterSelectionDialog extends StatelessWidget {
  const PrinterSelectionDialog({
    super.key,
    required this.devices,
    this.selected,
    this.isBusy,
    this.listenable,
    this.onSearchAgain,
    this.onClose,
  });

  /// Current paired devices. Re-read on every [listenable] notification.
  final List<PrinterDevice> Function() devices;

  /// Currently selected printer (marked in the list).
  final PrinterDevice? selected;

  /// Whether a discovery is running (shows a progress indicator).
  final bool Function()? isBusy;

  /// Notifies when [devices]/[isBusy] change (typically the bloc).
  final Listenable? listenable;

  /// Called by "BUSCAR DE NUEVO". When null the button is hidden.
  final Future<void> Function()? onSearchAgain;

  /// Called by "CERRAR" instead of popping with null, when provided.
  final VoidCallback? onClose;

  /// Shows the dialog and returns the chosen printer (null when dismissed).
  static Future<PrinterDevice?> show(
    BuildContext context, {
    required List<PrinterDevice> Function() devices,
    PrinterDevice? selected,
    bool Function()? isBusy,
    Listenable? listenable,
    Future<void> Function()? onSearchAgain,
  }) {
    return showDialog<PrinterDevice?>(
      context: context,
      builder: (BuildContext ctx) => PrinterSelectionDialog(
        devices: devices,
        selected: selected,
        isBusy: isBusy,
        listenable: listenable,
        onSearchAgain: onSearchAgain,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: ListenableBuilder(
          listenable: listenable ?? Listenable.merge(<Listenable>[]),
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
                        _Header(theme: theme),
                        if (busy)
                          LinearProgressIndicator(
                            minHeight: 3,
                            color: theme.colorScheme.secondary,
                            backgroundColor: Colors.grey.shade200,
                          ),
                        if (list.isEmpty)
                          _EmptyState(busy: busy, onSearchAgain: onSearchAgain)
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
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
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: Colors.grey.shade800,
                    ),
                    onPressed: onClose ?? () => Navigator.pop(context),
                    child: Text(
                      'CERRAR',
                      style: GoogleFonts.gabarito(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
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

class _Header extends StatelessWidget {
  const _Header({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      color: theme.colorScheme.secondary,
      child: Column(
        children: <Widget>[
          const ExcludeSemantics(
            child: Icon(
              Icons.bluetooth_searching_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(
              'SELECCIONAR IMPRESORA',
              textAlign: TextAlign.center,
              style: GoogleFonts.gabarito(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.busy, required this.onSearchAgain});

  final bool busy;
  final Future<void> Function()? onSearchAgain;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (busy)
            const SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(strokeWidth: 3),
            )
          else
            ExcludeSemantics(
              child: Icon(
                Icons.print_disabled_rounded,
                size: 48,
                color: Colors.grey.shade400,
              ),
            ),
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Text(
              busy
                  ? 'Buscando impresoras...'
                  : 'No se encontraron dispositivos emparejados',
              textAlign: TextAlign.center,
              style: GoogleFonts.gabarito(
                color: Colors.grey.shade700,
                fontSize: 14,
              ),
            ),
          ),
          if (onSearchAgain != null) ...<Widget>[
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: busy ? null : () => onSearchAgain!(),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: theme.colorScheme.secondary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'BUSCAR DE NUEVO',
                textAlign: TextAlign.center,
                style: GoogleFonts.gabarito(fontWeight: FontWeight.bold),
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
    final ThemeData theme = Theme.of(context);
    final PrinterCompatibility compat = PrinterCompatibility.forDeviceName(
      device.name,
    );
    final Color accent = theme.colorScheme.primary;
    final String chipLabel = compat.isKnownModel
        ? 'Papel ${_inches(compat.supportedPaperWidthsInches.first)}"'
        : 'Sin verificar';

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${device.name}, ${device.id}, $chipLabel'
          '${isSelected ? ', seleccionada' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: isSelected ? accent.withValues(alpha: 0.08) : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: compat.isKnownModel
                          ? accent.withValues(alpha: 0.1)
                          : Colors.grey.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      compat.isKnownModel
                          ? Icons.print_rounded
                          : Icons.bluetooth_rounded,
                      color: compat.isKnownModel
                          ? accent
                          : Colors.grey.shade700,
                      size: 20,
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
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          device.id,
                          style: GoogleFonts.gabarito(
                            color: Colors.grey.shade700,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        _CompatChip(
                          label: chipLabel,
                          verified: compat.isKnownModel,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isSelected
                        ? Icons.check_circle_rounded
                        : Icons.chevron_right_rounded,
                    color: isSelected ? Colors.green.shade700 : Colors.grey,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _inches(double w) =>
      w == w.roundToDouble() ? '${w.toInt()}' : '$w';
}

class _CompatChip extends StatelessWidget {
  const _CompatChip({required this.label, required this.verified});

  final String label;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final Color color = verified
        ? Theme.of(context).colorScheme.secondary
        : Colors.grey.shade700;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: GoogleFonts.gabarito(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}
