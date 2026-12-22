import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';

import '../printer_bloc.dart';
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

  /// Preview height used when the controls leave too little room: the page
  /// scrolls instead of overflowing.
  static const double _scrollPreviewHeight = 360;

  /// Below this much free height the preview would be too small, so the
  /// page switches to the scrolling layout.
  static const double _minInlinePreviewHeight = 280;

  static const double _radius = 14;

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
    final double textScale = (MediaQuery.textScalerOf(context).scale(14) / 14)
        .clamp(1.0, 2.0);

    return Consumer<PrinterBloc>(
      builder: (BuildContext context, PrinterBloc model, Widget? child) {
        final bool multiDoc = model.printerArgs.documents.length > 1;
        final bool hasError = model.error != null;

        return FadeTransition(
          opacity: _fadeAnimation,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double hPad = isMobile ? 16.0 : 24.0;
              // Rough height of everything above the preview. When the
              // preview would get too little room (landscape, large text)
              // the whole page scrolls instead.
              final double controlsEstimate =
                  (64 + 48 + 24 + (multiDoc ? 48 : 0) + (hasError ? 72 : 0)) *
                      textScale +
                  48;
              final bool scrollable =
                  constraints.maxHeight - controlsEstimate - 24 <
                  _minInlinePreviewHeight;

              final List<Widget> controls = <Widget>[
                _buildPrinterCard(context, model),
                if (hasError) ...<Widget>[
                  const SizedBox(height: 10),
                  _buildErrorBanner(model.error!),
                ],
                if (multiDoc) ...<Widget>[
                  const SizedBox(height: 12),
                  _buildDocumentSelector(model),
                ],
                const SizedBox(height: 12),
                _buildActionButtons(context, model),
                const SizedBox(height: 12),
                _buildPreviewHeading(),
                const SizedBox(height: 8),
              ];

              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                  child: scrollable
                      ? SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              ...controls,
                              SizedBox(
                                height: _scrollPreviewHeight,
                                child: _buildPreview(context, model),
                              ),
                            ],
                          ),
                        )
                      : Padding(
                          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              ...controls,
                              Expanded(child: _buildPreview(context, model)),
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

  Widget _buildPreviewHeading() {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Semantics(
      header: true,
      child: Text(
        'Vista previa',
        style: GoogleFonts.gabarito(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
    );
  }

  Widget _buildPreview(BuildContext context, PrinterBloc model) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bytes = model.pdfBytes;
    Widget child;
    if (bytes == null) {
      child = const Center(child: CircularProgressIndicator());
    } else if (model.printerArgs.pdfViewerBuilder != null) {
      child = model.printerArgs.pdfViewerBuilder!(context, bytes);
    } else {
      // Only the viewer chrome is restyled (no gray backdrop, no page
      // shadow); the PDF bytes and rasterization are untouched.
      child = PdfPreview(
        build: (format) => bytes,
        allowPrinting: false,
        allowSharing: false,
        canChangePageFormat: false,
        canChangeOrientation: false,
        useActions: false,
        padding: EdgeInsets.zero,
        previewPageMargin: const EdgeInsets.all(6),
        scrollViewDecoration: const BoxDecoration(),
        pdfPreviewPageDecoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: scheme.outlineVariant),
        ),
      );
    }
    return Semantics(
      label: 'Vista previa del documento',
      container: true,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(_radius),
          border: Border.all(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }

  Widget _buildPrinterCard(BuildContext context, PrinterBloc model) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool busy = model.busy;
    final String? printerName = model.selected?.name;
    final String subtitle = printerName ?? 'Sin impresora seleccionada';
    final String metadata =
        'BIXOLON · ${_inches(model.requiredPaperWidthInches)} pulgadas';

    return Semantics(
      button: true,
      enabled: !busy,
      label: 'Seleccionar impresora. $subtitle. $metadata',
      excludeSemantics: true,
      onTap: busy ? null : () => model.showSelectDialog(context),
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radius),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey<String>('printer_card'),
          onTap: busy ? null : () => model.showSelectDialog(context),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.print_outlined,
                    size: 22,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Seleccionar impresora',
                        style: GoogleFonts.gabarito(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: GoogleFonts.gabarito(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        metadata,
                        style: GoogleFonts.gabarito(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (busy)
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: scheme.primary,
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Error: $message',
      excludeSemantics: true,
      child: Container(
        key: const ValueKey<String>('printer_error_banner'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(_radius),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(
              Icons.error_outline_rounded,
              color: scheme.onErrorContainer,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.gabarito(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: scheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentSelector(PrinterBloc model) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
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
              showCheckmark: false,
              backgroundColor: scheme.surface,
              selectedColor: scheme.primary.withValues(alpha: 0.12),
              side: BorderSide(
                color: isSelected ? scheme.primary : scheme.outlineVariant,
              ),
              labelStyle: GoogleFonts.gabarito(
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? scheme.primary : scheme.onSurfaceVariant,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, PrinterBloc model) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final RoundedRectangleBorder shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );
    final TextStyle textStyle = GoogleFonts.gabarito(
      fontSize: 14,
      fontWeight: FontWeight.w600,
    );
    // Visual height 42; the padded tap target keeps the touch area at 48.
    const Size minSize = Size(0, 42);

    final bool busy = model.busy;
    final bool canPrint = model.canPrint;

    final Widget adjustButton = OutlinedButton.icon(
      onPressed: busy ? null : () => model.showSelectDialog(context),
      icon: const Icon(Icons.settings_outlined, size: 20),
      label: const Text('Ajustar'),
      style: OutlinedButton.styleFrom(
        minimumSize: minSize,
        tapTargetSize: MaterialTapTargetSize.padded,
        foregroundColor: scheme.primary,
        side: BorderSide(color: scheme.outlineVariant),
        shape: shape,
        textStyle: textStyle,
      ),
    );

    final Widget printButton = FilledButton.icon(
      onPressed: canPrint
          ? () async {
              final bool ok = model.printerArgs.documents.length > 1
                  ? await model.printAllDocuments()
                  : await model.printCurrentDocument();
              if (context.mounted && ok) {
                if (model.printerArgs.onSuccessPrint != null) {
                  model.printerArgs.onSuccessPrint!();
                }
              }
            }
          : null,
      icon: busy
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: scheme.primary,
              ),
            )
          : const Icon(Icons.print_outlined, size: 20),
      label: Text(busy ? 'Imprimiendo...' : 'Imprimir'),
      style: FilledButton.styleFrom(
        minimumSize: minSize,
        tapTargetSize: MaterialTapTargetSize.padded,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        shape: shape,
        textStyle: textStyle,
      ),
    );

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          Tooltip(message: 'Seleccionar impresora', child: adjustButton),
          if (!canPrint && !busy)
            Tooltip(
              message: 'Seleccione una impresora compatible',
              child: printButton,
            )
          else
            printButton,
        ],
      ),
    );
  }

  static String _inches(double w) =>
      w == w.roundToDouble() ? '${w.toInt()}' : '$w';
}
