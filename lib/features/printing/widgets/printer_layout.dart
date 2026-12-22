import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';

import '../printer_bloc.dart';
import '../printer_compatibility.dart';
import '../../../utils/responsive.dart';

class PrinterLayout extends StatefulWidget {
  const PrinterLayout({super.key});

  @override
  State<PrinterLayout> createState() => _PrinterLayoutState();
}

class _PrinterLayoutState extends State<PrinterLayout>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  /// Max content width on tablets / wide screens.
  static const double _maxContentWidth = 720;

  /// Minimum height of the PDF preview; controls above scroll instead.
  static const double _minPreviewHeight = 360;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeIn,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isMobile = AppResponsiveExtension(context).isMobile;
    final double textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

    return Consumer<PrinterBloc>(
      builder: (BuildContext context, PrinterBloc model, Widget? child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double hPad = isMobile ? 20.0 : 40.0;
              // Rough height used by the controls above the preview; the
              // preview takes the rest of the viewport but never less than
              // _minPreviewHeight (the page scrolls instead of overflowing).
              final double controlsEstimate =
                  (model.printerArgs.documents.length > 1 ? 380 : 330) *
                  textScale.clamp(1.0, 2.0);
              final double previewHeight =
                  (constraints.maxHeight - controlsEstimate - 48).clamp(
                    _minPreviewHeight,
                    double.infinity,
                  );

              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: hPad,
                      vertical: 24.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _buildStatusHeader(model),
                        if (model.error != null) ...<Widget>[
                          const SizedBox(height: 12),
                          _buildErrorBanner(model.error!),
                        ],
                        const SizedBox(height: 16),
                        _buildPaperWidthSelector(model),
                        if (model.compatibility?.unverifiedWarning !=
                            null) ...<Widget>[
                          const SizedBox(height: 12),
                          _buildUnverifiedNotice(
                            model.compatibility!.unverifiedWarning!,
                          ),
                        ],
                        const SizedBox(height: 20),
                        if (model.printerArgs.documents.length > 1) ...<Widget>[
                          _buildDocumentSelector(model),
                          const SizedBox(height: 16),
                        ],
                        _buildActionButtons(context, model, constraints),
                        const SizedBox(height: 24),
                        SizedBox(
                          height: previewHeight,
                          child: _buildPreview(context, model),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildPreview(BuildContext context, PrinterBloc model) {
    final bytes = model.pdfBytes;
    Widget child;
    if (bytes == null) {
      child = const Center(child: CircularProgressIndicator());
    } else if (model.printerArgs.pdfViewerBuilder != null) {
      child = model.printerArgs.pdfViewerBuilder!(context, bytes);
    } else {
      child = PdfPreview(
        build: (format) => bytes,
        allowPrinting: false,
        allowSharing: false,
        canChangePageFormat: false,
        canChangeOrientation: false,
      );
    }
    return Semantics(
      label: 'Vista previa del documento',
      container: true,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade200),
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }

  Widget _buildStatusHeader(PrinterBloc model) {
    final ThemeData theme = Theme.of(context);
    final bool isConnected = model.selected != null;
    final bool busy = model.busy;
    final Color accent = isConnected
        ? theme.colorScheme.secondary
        : theme.colorScheme.primary;

    final String title = busy
        ? 'Procesando...'
        : (isConnected ? 'Impresora Lista' : 'Configurar Impresora');
    final String name =
        model.selected?.name ?? 'No se ha detectado dispositivo';
    final String paper = 'Papel ${_inches(model.paperWidthInches)}"';
    final String subtitle = isConnected ? '$name · $paper' : name;

    return Semantics(
      container: true,
      liveRegion: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: <Widget>[
            if (busy)
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 3, color: accent),
              )
            else
              Icon(
                isConnected
                    ? Icons.print_rounded
                    : Icons.print_disabled_rounded,
                color: accent,
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: GoogleFonts.gabarito(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: accent,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.gabarito(
                      fontSize: 12,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
            if (isConnected && !busy) ...<Widget>[
              const SizedBox(width: 8),
              Icon(
                Icons.check_circle_rounded,
                color: Colors.green.shade700,
                size: 20,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    final Color error = Theme.of(context).colorScheme.error;
    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Error: $message',
      excludeSemantics: true,
      child: Container(
        key: const ValueKey<String>('printer_error_banner'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: error.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: error.withValues(alpha: 0.4)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(Icons.error_outline_rounded, color: error, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.gabarito(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: error,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnverifiedNotice(String message) {
    return Semantics(
      container: true,
      label: 'Aviso: $message',
      excludeSemantics: true,
      child: Container(
        key: const ValueKey<String>('printer_unverified_notice'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(Icons.info_outline_rounded, color: Colors.grey.shade700),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.gabarito(
                  fontSize: 12,
                  color: Colors.grey.shade800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaperWidthSelector(PrinterBloc model) {
    final ThemeData theme = Theme.of(context);
    final PrinterCompatibility? compat = model.compatibility;
    final List<double> widths = model.supportedPaperWidthsInches;
    final double current = model.paperWidthInches;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            'Ancho de papel',
            style: GoogleFonts.gabarito(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: Colors.grey.shade800,
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<double>(
            key: const ValueKey<String>('printer_paper_width'),
            showSelectedIcon: false,
            emptySelectionAllowed: true,
            selected: widths.contains(current) ? <double>{current} : <double>{},
            style: ButtonStyle(
              minimumSize: const WidgetStatePropertyAll<Size>(Size(48, 48)),
              textStyle: WidgetStatePropertyAll<TextStyle>(
                GoogleFonts.gabarito(fontWeight: FontWeight.bold),
              ),
              backgroundColor: WidgetStateProperty.resolveWith<Color?>(
                (Set<WidgetState> s) => s.contains(WidgetState.selected)
                    ? theme.colorScheme.secondary.withValues(alpha: 0.15)
                    : null,
              ),
            ),
            segments: <ButtonSegment<double>>[
              for (final double w in widths)
                ButtonSegment<double>(
                  value: w,
                  enabled:
                      !model.busy && (compat?.supportsPaperWidth(w) ?? true),
                  label: Semantics(
                    label:
                        'Papel de ${_inches(w)} pulgadas'
                        '${(compat?.supportsPaperWidth(w) ?? true) ? '' : ', no disponible para esta impresora'}',
                    excludeSemantics: true,
                    child: Text('${_inches(w)}"'),
                  ),
                  tooltip: (compat?.supportsPaperWidth(w) ?? true)
                      ? 'Papel de ${_inches(w)} pulgadas'
                      : 'Esta impresora no admite papel de ${_inches(w)} pulgadas',
                ),
            ],
            onSelectionChanged: (Set<double> v) {
              if (v.isNotEmpty) model.setPaperWidthInches(v.first);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentSelector(PrinterBloc model) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: model.printerArgs.documents.map((doc) {
          final isSelected = model.selectedDocument == doc;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(doc.name),
              selected: isSelected,
              onSelected: (_) => model.setSelectedDocument(doc),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              selectedColor: Theme.of(context).colorScheme.secondary
                  .withValues(alpha: 0.2),
              labelStyle: GoogleFonts.gabarito(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected
                    ? Theme.of(context).colorScheme.secondary
                    : Colors.grey.shade700,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    PrinterBloc model,
    BoxConstraints constraints,
  ) {
    final ThemeData theme = Theme.of(context);
    final double textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final bool stacked = constraints.maxWidth < 380 || textScale > 1.3;

    final Widget printButton = _buildActionButton(
      label: model.busy ? 'IMPRIMIENDO...' : 'IMPRIMIR',
      icon: Icons.print_rounded,
      color: theme.colorScheme.primary,
      onPressed: model.busy
          ? null
          : () async {
              final bool ok = model.printerArgs.documents.length > 1
                  ? await model.printAllDocuments()
                  : await model.printCurrentDocument();
              if (context.mounted && ok) {
                if (model.printerArgs.onSuccessPrint != null) {
                  model.printerArgs.onSuccessPrint!();
                }
              }
            },
    );
    final Widget adjustButton = _buildActionButton(
      label: 'AJUSTAR',
      icon: Icons.settings_rounded,
      color: theme.colorScheme.secondary,
      onPressed: model.busy ? null : () => model.showSelectDialog(context),
      isSecondary: true,
      tooltip: 'Seleccionar impresora',
    );

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          printButton,
          const SizedBox(height: 12),
          adjustButton,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(flex: 2, child: printButton),
        const SizedBox(width: 12),
        Expanded(child: adjustButton),
      ],
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback? onPressed,
    bool isSecondary = false,
    String? tooltip,
  }) {
    final Text text = Text(
      label,
      textAlign: TextAlign.center,
      style: GoogleFonts.gabarito(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.5,
      ),
    );
    final RoundedRectangleBorder shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    const Size minSize = Size(48, 52);
    final Widget button = isSecondary
        ? OutlinedButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 20),
            label: text,
            style: OutlinedButton.styleFrom(
              minimumSize: minSize,
              shape: shape,
              foregroundColor: color,
              backgroundColor: color.withValues(alpha: 0.1),
              side: BorderSide(color: color.withValues(alpha: 0.2)),
            ),
          )
        : FilledButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 20),
            label: text,
            style: FilledButton.styleFrom(
              minimumSize: minSize,
              shape: shape,
              backgroundColor: color,
              foregroundColor: Colors.white,
              elevation: onPressed != null ? 4 : 0,
              shadowColor: color.withValues(alpha: 0.3),
            ),
          );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }

  static String _inches(double w) =>
      w == w.roundToDouble() ? '${w.toInt()}' : '$w';
}
