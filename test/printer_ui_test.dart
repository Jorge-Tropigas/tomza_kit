import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:tomza_kit/tomza_kit.dart';

const ColorScheme _schemeA = ColorScheme.light(
  primary: Color(0xFFC62828),
  secondary: Color(0xFF1565C0),
);
const ColorScheme _schemeB = ColorScheme.light(
  primary: Color(0xFF2E7D32),
  secondary: Color(0xFFEF6C00),
);

/// Wraps [child] in a MaterialApp with the given [textScale] and [scheme].
Widget _app(
  Widget child, {
  double textScale = 1.0,
  ColorScheme scheme = _schemeA,
}) {
  return MaterialApp(
    theme: ThemeData(colorScheme: scheme),
    builder: (BuildContext context, Widget? c) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: c!,
    ),
    home: Scaffold(body: child),
  );
}

void _setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Opens the dialog from a button.
Future<void> _openDialog(
  WidgetTester tester, {
  required List<PrinterDevice> Function() devices,
  PrinterDevice? selected,
  double? requiredPaperWidthInches,
  bool Function()? isBusy,
  Listenable? listenable,
  Future<void> Function()? onSearchAgain,
  void Function(PrinterDevice?)? onResult,
  double textScale = 1.0,
  bool settle = true,
}) async {
  await tester.pumpWidget(
    _app(
      Builder(
        builder: (BuildContext context) => Center(
          child: ElevatedButton(
            onPressed: () async {
              final PrinterDevice? r = await PrinterSelectionDialog.show(
                context,
                devices: devices,
                selected: selected,
                requiredPaperWidthInches: requiredPaperWidthInches,
                isBusy: isBusy,
                listenable: listenable,
                onSearchAgain: onSearchAgain,
              );
              onResult?.call(r);
            },
            child: const Text('open'),
          ),
        ),
      ),
      textScale: textScale,
    ),
  );
  await tester.tap(find.text('open'));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

class _Notifier extends ChangeNotifier {
  void poke() => notifyListeners();
}

void main() {
  setUpAll(() {
    // Never hit the network for fonts in tests.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  // google_fonts logs an async error when the font asset is missing and
  // fetching is disabled; the fallback font is used, so ignore only that.
  late FlutterExceptionHandler? originalOnError;
  setUp(() {
    originalOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails d) {
      if (d.exceptionAsString().contains('google_fonts') ||
          d.exceptionAsString().contains('GoogleFonts') ||
          d.exceptionAsString().contains('Gabarito')) {
        return;
      }
      originalOnError?.call(d);
    };
  });
  tearDown(() => FlutterError.onError = originalOnError);

  group('PrinterSelectionDialog', () {
    testWidgets('empty state shows read-only paper width and Actualizar', (
      WidgetTester tester,
    ) async {
      int searches = 0;
      await _openDialog(
        tester,
        devices: () => <PrinterDevice>[],
        requiredPaperWidthInches: 2.0,
        onSearchAgain: () async => searches++,
      );
      expect(find.text('Seleccionar impresora'), findsOneWidget);
      expect(find.text('Papel requerido: 2 pulgadas'), findsOneWidget);
      expect(
        find.text('No se encontraron impresoras compatibles'),
        findsOneWidget,
      );
      expect(find.textContaining('SPP-R200III'), findsOneWidget);
      expect(find.text('Cerrar'), findsOneWidget);
      // No interactive paper-width control in the dialog.
      expect(find.byType(SegmentedButton<double>), findsNothing);
      await tester.tap(find.text('Actualizar'));
      await tester.pump();
      expect(searches, 1);
    });

    testWidgets('3" hint names the SPP-R310', (WidgetTester tester) async {
      await _openDialog(
        tester,
        devices: () => <PrinterDevice>[],
        requiredPaperWidthInches: 3.0,
      );
      expect(find.text('Papel requerido: 3 pulgadas'), findsOneWidget);
      expect(find.textContaining('SPP-R310'), findsOneWidget);
    });

    testWidgets('busy empty state shows progress and disables Actualizar', (
      WidgetTester tester,
    ) async {
      await _openDialog(
        tester,
        devices: () => <PrinterDevice>[],
        isBusy: () => true,
        onSearchAgain: () async {},
        settle: false,
      );
      expect(find.text('Buscando impresoras...'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final TextButton refresh = tester.widget<TextButton>(
        find.ancestor(
          of: find.text('Actualizar'),
          matching: find.byType(TextButton),
        ),
      );
      expect(refresh.onPressed, isNull);
    });

    testWidgets('lists devices with name, MAC and selected indicator', (
      WidgetTester tester,
    ) async {
      final List<PrinterDevice> list = <PrinterDevice>[
        PrinterDevice(id: 'AA:BB:CC:DD:EE:01', name: 'SPP-R200III'),
        PrinterDevice(id: 'AA:BB:CC:DD:EE:02', name: 'SPP-R200III-B'),
      ];
      await _openDialog(tester, devices: () => list, selected: list.first);
      expect(find.text('SPP-R200III'), findsOneWidget);
      expect(find.text('AA:BB:CC:DD:EE:01'), findsOneWidget);
      expect(find.text('SPP-R200III-B'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    });

    testWidgets('tapping a device returns it', (WidgetTester tester) async {
      final List<PrinterDevice> list = <PrinterDevice>[
        PrinterDevice(id: 'AA:BB:CC:DD:EE:01', name: 'SPP-R200III'),
        PrinterDevice(id: 'AA:BB:CC:DD:EE:02', name: 'SPP-R200III-B'),
      ];
      PrinterDevice? result;
      await _openDialog(
        tester,
        devices: () => list,
        onResult: (PrinterDevice? r) => result = r,
      );
      await tester.tap(find.text('SPP-R200III-B'));
      await tester.pumpAndSettle();
      expect(result, list[1]);
      expect(find.text('Seleccionar impresora'), findsNothing);
    });

    testWidgets('Cerrar returns null', (WidgetTester tester) async {
      PrinterDevice? result = PrinterDevice(id: 'x', name: 'x');
      await _openDialog(
        tester,
        devices: () => <PrinterDevice>[],
        onResult: (PrinterDevice? r) => result = r,
      );
      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();
      expect(result, isNull);
      expect(find.text('Seleccionar impresora'), findsNothing);
    });

    testWidgets('rebuilds when the listenable notifies', (
      WidgetTester tester,
    ) async {
      final _Notifier notifier = _Notifier();
      addTearDown(notifier.dispose);
      List<PrinterDevice> list = <PrinterDevice>[];
      await _openDialog(
        tester,
        devices: () => list,
        listenable: notifier,
        onSearchAgain: () async {},
      );
      expect(
        find.text('No se encontraron impresoras compatibles'),
        findsOneWidget,
      );
      list = <PrinterDevice>[PrinterDevice(id: 'AA:01', name: 'SPP-R200III')];
      notifier.poke();
      await tester.pumpAndSettle();
      expect(find.text('SPP-R200III'), findsOneWidget);
      expect(
        find.text('No se encontraron impresoras compatibles'),
        findsNothing,
      );
    });

    testWidgets('no overflow at 320x568, text scale 2.0 (list)', (
      WidgetTester tester,
    ) async {
      _setSize(tester, const Size(320, 568));
      final List<PrinterDevice> list = List<PrinterDevice>.generate(
        8,
        (int i) => PrinterDevice(
          id: 'AA:BB:CC:DD:EE:0$i',
          name: 'SPP-R200III con un nombre bastante largo $i',
        ),
      );
      await _openDialog(
        tester,
        devices: () => list,
        selected: list[1],
        requiredPaperWidthInches: 2.0,
        onSearchAgain: () async {},
        textScale: 2.0,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Cerrar'), findsOneWidget);
    });

    testWidgets('no overflow in landscape 568x320, text scale 2.0 (empty)', (
      WidgetTester tester,
    ) async {
      _setSize(tester, const Size(568, 320));
      await _openDialog(
        tester,
        devices: () => <PrinterDevice>[],
        requiredPaperWidthInches: 3.0,
        onSearchAgain: () async {},
        textScale: 2.0,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Cerrar'), findsOneWidget);
    });

    testWidgets('uses the active theme colors (another app theme)', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (BuildContext context) => TextButton(
              onPressed: () => PrinterSelectionDialog.show(
                context,
                devices: () => <PrinterDevice>[],
                requiredPaperWidthInches: 2.0,
              ),
              child: const Text('open'),
            ),
          ),
          scheme: _schemeB,
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final Icon icon = tester.widget<Icon>(find.byIcon(Icons.print_outlined));
      expect(icon.color, _schemeB.primary);
    });
  });

  group('PrinterBlocConfig model filter', () {
    test('2" documents offer SPP-R200III only', () {
      expect(
        PrinterBlocConfig.isCompatibleWithPaperWidth('SPP-R200III', 2.0),
        isTrue,
      );
      expect(
        PrinterBlocConfig.isCompatibleWithPaperWidth('SPP-R310', 2.0),
        isFalse,
      );
      expect(
        PrinterBlocConfig.isCompatibleWithPaperWidth('JBL Speaker', 2.0),
        isFalse,
      );
    });

    test('3" documents offer SPP-R310 only', () {
      expect(
        PrinterBlocConfig.isCompatibleWithPaperWidth('SPP-R310', 3.0),
        isTrue,
      );
      expect(
        PrinterBlocConfig.isCompatibleWithPaperWidth('SPP-R200III', 3.0),
        isFalse,
      );
      expect(
        PrinterBlocConfig.isCompatibleWithPaperWidth('SPP-R3100', 3.0),
        isFalse,
      );
    });

    test('other widths are not filtered', () {
      expect(
        PrinterBlocConfig.isCompatibleWithPaperWidth('Anything', 4.0),
        isTrue,
      );
    });
  });

  group('PrinterLayout', () {
    setUp(() {
      // Fail permission requests immediately so discovery finishes (no
      // platform plugin in tests) and the bloc reports an error.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('flutter.baseflow.com/permissions/methods'),
            (MethodCall call) async => throw PlatformException(code: 'test'),
          );
    });

    PrinterBloc buildBloc({
      int docs = 1,
      double? width = 3.0,
      double? argsWidth,
      VoidCallback? onSuccess,
    }) {
      final Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3]);
      return PrinterBloc(
        printerArgs: PrinterArguments(
          paperWidthInches: argsWidth,
          onSuccessPrint: onSuccess,
          documents: <PrinterDocument>[
            for (int i = 0; i < docs; i++)
              PrinterDocument(
                name: i == 0 ? 'Factura' : 'Constancia',
                bytes: bytes,
                paperWidthInches: width,
              ),
          ],
          pdfViewerBuilder: (BuildContext c, Uint8List b) =>
              const Center(child: Text('PDF')),
          onPrint: ({
            required Uint8List pdfBytes,
            required String macAddress,
            required int dpi,
            required double paperWidthInches,
          }) async => true,
        ),
      );
    }

    Future<PrinterBloc> pumpLayout(
      WidgetTester tester, {
      int docs = 1,
      double? width = 3.0,
      double? argsWidth,
      double textScale = 1.0,
      ColorScheme scheme = _schemeA,
      VoidCallback? onSuccess,
    }) async {
      final PrinterBloc bloc = buildBloc(
        docs: docs,
        width: width,
        argsWidth: argsWidth,
        onSuccess: onSuccess,
      );
      addTearDown(bloc.dispose);
      await tester.pumpWidget(
        _app(
          ChangeNotifierProvider<PrinterBloc>.value(
            value: bloc,
            child: const PrinterLayout(),
          ),
          textScale: textScale,
          scheme: scheme,
        ),
      );
      await tester.pumpAndSettle();
      return bloc;
    }

    FilledButton printButton(WidgetTester tester) =>
        tester.widget<FilledButton>(find.byType(FilledButton));

    testWidgets('shows bloc.error in an inline banner', (
      WidgetTester tester,
    ) async {
      // Discovery fails without platform plugins and sets an error.
      final PrinterBloc bloc = await pumpLayout(tester);
      expect(bloc.error, isNotNull);
      expect(
        find.byKey(const ValueKey<String>('printer_error_banner')),
        findsOneWidget,
      );
      expect(find.text(bloc.error!), findsOneWidget);
    });

    testWidgets('has no paper-width selector', (WidgetTester tester) async {
      await pumpLayout(tester);
      expect(find.text('Ancho de papel'), findsNothing);
      expect(find.byType(SegmentedButton<double>), findsNothing);
    });

    testWidgets('no printer: card, metadata and disabled Imprimir', (
      WidgetTester tester,
    ) async {
      await pumpLayout(tester, width: 2.0);
      expect(find.text('Seleccionar impresora'), findsOneWidget);
      expect(find.text('Sin impresora seleccionada'), findsOneWidget);
      expect(find.text('BIXOLON · 2 pulgadas'), findsOneWidget);
      expect(find.text('Vista previa'), findsOneWidget);
      expect(find.text('Ajustar'), findsNothing);
      expect(find.text('Imprimir'), findsOneWidget);
      expect(printButton(tester).onPressed, isNull);
    });

    testWidgets('compatible printer: shows its name, enables Imprimir', (
      WidgetTester tester,
    ) async {
      final PrinterBloc bloc = await pumpLayout(tester, width: 2.0);
      bloc.setSelected(PrinterDevice(id: 'AA:01', name: 'SPP-R200III'));
      await tester.pumpAndSettle();
      expect(find.text('SPP-R200III'), findsOneWidget);
      expect(find.text('Sin impresora seleccionada'), findsNothing);
      expect(find.textContaining('onectad'), findsNothing);
      expect(find.textContaining('Lista'), findsNothing);
      expect(printButton(tester).onPressed, isNotNull);
    });

    testWidgets('3" document: SPP-R310 enables Imprimir, R200 does not', (
      WidgetTester tester,
    ) async {
      final PrinterBloc bloc = await pumpLayout(tester, width: 3.0);
      expect(find.text('BIXOLON · 3 pulgadas'), findsOneWidget);
      bloc.setSelected(PrinterDevice(id: 'AA:03', name: 'SPP-R310'));
      await tester.pumpAndSettle();
      expect(printButton(tester).onPressed, isNotNull);
      bloc.setSelected(PrinterDevice(id: 'AA:01', name: 'SPP-R200III'));
      await tester.pumpAndSettle();
      // Incompatible printer is rejected: the R310 selection stays.
      expect(bloc.selected?.name, 'SPP-R310');
      expect(bloc.error, contains('no es compatible'));
    });

    testWidgets('card opens the selection dialog', (WidgetTester tester) async {
      await pumpLayout(tester, width: 2.0);
      await tester.tap(find.byKey(const ValueKey<String>('printer_card')));
      await tester.pumpAndSettle();
      expect(find.byType(PrinterSelectionDialog), findsOneWidget);
      expect(find.text('Papel requerido: 2 pulgadas'), findsOneWidget);
    });

    testWidgets('Imprimir shares the row with Vista previa, title on left', (
      WidgetTester tester,
    ) async {
      await pumpLayout(tester);
      final Rect title = tester.getRect(find.text('Vista previa'));
      final Rect button = tester.getRect(find.byType(FilledButton));
      expect((title.center.dy - button.center.dy).abs(), lessThan(8));
      expect(title.left, lessThan(button.left));
      expect(button.height, greaterThanOrEqualTo(42));
    });

    testWidgets('Imprimir runs the print callback once a printer is chosen', (
      WidgetTester tester,
    ) async {
      int successes = 0;
      final PrinterBloc bloc = await pumpLayout(
        tester,
        onSuccess: () => successes++,
      );
      expect(printButton(tester).onPressed, isNull);
      bloc.setSelected(PrinterDevice(id: 'AA:03', name: 'SPP-R310'));
      await tester.pumpAndSettle();
      expect(printButton(tester).onPressed, isNotNull);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(successes, 1);
    });

    testWidgets('width given only in PrinterArguments drives card and dialog', (
      WidgetTester tester,
    ) async {
      await pumpLayout(tester, width: null, argsWidth: 2.0);
      expect(find.text('BIXOLON · 2 pulgadas'), findsOneWidget);
      expect(find.text('BIXOLON · 3 pulgadas'), findsNothing);
      await tester.tap(find.byKey(const ValueKey<String>('printer_card')));
      await tester.pumpAndSettle();
      expect(find.text('Papel requerido: 2 pulgadas'), findsOneWidget);
    });

    testWidgets('uses the active theme colors (another app theme)', (
      WidgetTester tester,
    ) async {
      await pumpLayout(tester, scheme: _schemeB);
      final Icon icon = tester.widget<Icon>(
        find.descendant(
          of: find.byKey(const ValueKey<String>('printer_card')),
          matching: find.byIcon(Icons.print_outlined),
        ),
      );
      expect(icon.color, _schemeB.primary);
    });

    testWidgets('document selector appears only with several documents', (
      WidgetTester tester,
    ) async {
      await pumpLayout(tester);
      expect(find.byType(ChoiceChip), findsNothing);
    });

    testWidgets('multi-document selector is shown', (
      WidgetTester tester,
    ) async {
      await pumpLayout(tester, docs: 2);
      expect(find.text('Factura'), findsOneWidget);
      expect(find.text('Constancia'), findsOneWidget);
    });

    for (final Size size in <Size>[
      const Size(320, 568),
      const Size(568, 320),
      const Size(1024, 768),
    ]) {
      testWidgets('no overflow at ${size.width}x${size.height}, scale 2.0', (
        WidgetTester tester,
      ) async {
        _setSize(tester, size);
        final PrinterBloc bloc = await pumpLayout(
          tester,
          docs: 2,
          textScale: 2.0,
        );
        bloc.setSelected(PrinterDevice(id: 'AA:03', name: 'SPP-R310'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('no overflow at ${size.width}x${size.height}, scale 1.0', (
        WidgetTester tester,
      ) async {
        _setSize(tester, size);
        final PrinterBloc bloc = await pumpLayout(tester, docs: 2);
        bloc.setSelected(PrinterDevice(id: 'AA:03', name: 'SPP-R310'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('PrinterPage', () {
    testWidgets('AppBar uses theme primary / onPrimary and title Impresión', (
      WidgetTester tester,
    ) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('flutter.baseflow.com/permissions/methods'),
            (MethodCall call) async => throw PlatformException(code: 'test'),
          );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(colorScheme: _schemeB),
          home: PrinterPage(
            printerArgs: PrinterArguments(
              documents: <PrinterDocument>[
                PrinterDocument(
                  name: 'Factura',
                  bytes: Uint8List.fromList(<int>[1]),
                ),
              ],
              pdfViewerBuilder: (BuildContext c, Uint8List b) =>
                  const SizedBox(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final AppBar bar = tester.widget<AppBar>(find.byType(AppBar));
      expect(bar.backgroundColor, _schemeB.primary);
      expect(bar.foregroundColor, _schemeB.onPrimary);
      expect(bar.elevation, 0);
      expect(find.text('Impresión'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
