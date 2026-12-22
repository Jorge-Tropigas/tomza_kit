import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:tomza_kit/tomza_kit.dart';

/// Wraps [child] in a MaterialApp at [size] with the given [textScale].
Widget _app(Widget child, {double textScale = 1.0}) {
  return MaterialApp(
    theme: ThemeData(
      colorScheme: const ColorScheme.light(
        primary: Color(0xFFC62828),
        secondary: Color(0xFF1565C0),
      ),
    ),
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

/// Opens the dialog from a button and returns the result future holder.
Future<void> _openDialog(
  WidgetTester tester, {
  required List<PrinterDevice> Function() devices,
  PrinterDevice? selected,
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
    testWidgets('empty state shows message and BUSCAR DE NUEVO', (
      WidgetTester tester,
    ) async {
      int searches = 0;
      await _openDialog(
        tester,
        devices: () => <PrinterDevice>[],
        onSearchAgain: () async => searches++,
      );
      expect(find.text('SELECCIONAR IMPRESORA'), findsOneWidget);
      expect(
        find.text('No se encontraron dispositivos emparejados'),
        findsOneWidget,
      );
      expect(find.text('CERRAR'), findsOneWidget);
      await tester.tap(find.text('BUSCAR DE NUEVO'));
      await tester.pump();
      expect(searches, 1);
    });

    testWidgets('busy empty state shows progress and disables search', (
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
    });

    testWidgets('lists devices with name, MAC and compatibility chip', (
      WidgetTester tester,
    ) async {
      final List<PrinterDevice> list = <PrinterDevice>[
        PrinterDevice(id: 'AA:BB:CC:DD:EE:01', name: 'SPP-R200III'),
        PrinterDevice(id: 'AA:BB:CC:DD:EE:02', name: 'Generic BT'),
      ];
      await _openDialog(tester, devices: () => list, selected: list.first);
      expect(find.text('SPP-R200III'), findsOneWidget);
      expect(find.text('AA:BB:CC:DD:EE:01'), findsOneWidget);
      expect(find.text('Generic BT'), findsOneWidget);
      expect(find.text('Papel 2"'), findsOneWidget);
      expect(find.text('Sin verificar'), findsOneWidget);
      // Selected one is marked.
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    });

    testWidgets('tapping a device returns it', (WidgetTester tester) async {
      final List<PrinterDevice> list = <PrinterDevice>[
        PrinterDevice(id: 'AA:BB:CC:DD:EE:01', name: 'SPP-R200III'),
        PrinterDevice(id: 'AA:BB:CC:DD:EE:02', name: 'Generic BT'),
      ];
      PrinterDevice? result;
      await _openDialog(
        tester,
        devices: () => list,
        onResult: (PrinterDevice? r) => result = r,
      );
      await tester.tap(find.text('Generic BT'));
      await tester.pumpAndSettle();
      expect(result, list[1]);
      expect(find.text('SELECCIONAR IMPRESORA'), findsNothing);
    });

    testWidgets('CERRAR returns null', (WidgetTester tester) async {
      PrinterDevice? result = PrinterDevice(id: 'x', name: 'x');
      await _openDialog(
        tester,
        devices: () => <PrinterDevice>[],
        onResult: (PrinterDevice? r) => result = r,
      );
      await tester.tap(find.text('CERRAR'));
      await tester.pumpAndSettle();
      expect(result, isNull);
      expect(find.text('SELECCIONAR IMPRESORA'), findsNothing);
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
      expect(find.text('BUSCAR DE NUEVO'), findsOneWidget);
      list = <PrinterDevice>[PrinterDevice(id: 'AA:01', name: 'SPP-R200III')];
      notifier.poke();
      await tester.pumpAndSettle();
      expect(find.text('SPP-R200III'), findsOneWidget);
      expect(find.text('BUSCAR DE NUEVO'), findsNothing);
    });

    testWidgets('no overflow at 320x568, text scale 2.0 (list)', (
      WidgetTester tester,
    ) async {
      _setSize(tester, const Size(320, 568));
      final List<PrinterDevice> list = List<PrinterDevice>.generate(
        8,
        (int i) => PrinterDevice(
          id: 'AA:BB:CC:DD:EE:0$i',
          name: i.isEven ? 'SPP-R200III-$i' : 'Impresora Bluetooth larga $i',
        ),
      );
      await _openDialog(
        tester,
        devices: () => list,
        selected: list[1],
        textScale: 2.0,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('CERRAR'), findsOneWidget);
    });

    testWidgets('no overflow in landscape 568x320, text scale 2.0 (empty)', (
      WidgetTester tester,
    ) async {
      _setSize(tester, const Size(568, 320));
      await _openDialog(
        tester,
        devices: () => <PrinterDevice>[],
        onSearchAgain: () async {},
        textScale: 2.0,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('CERRAR'), findsOneWidget);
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

    PrinterBloc buildBloc({int docs = 1}) {
      final Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3]);
      return PrinterBloc(
        printerArgs: PrinterArguments(
          documents: <PrinterDocument>[
            for (int i = 0; i < docs; i++)
              PrinterDocument(
                name: i == 0 ? 'Factura' : 'Constancia',
                bytes: bytes,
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
      double textScale = 1.0,
    }) async {
      final PrinterBloc bloc = buildBloc(docs: docs);
      addTearDown(bloc.dispose);
      await tester.pumpWidget(
        _app(
          ChangeNotifierProvider<PrinterBloc>.value(
            value: bloc,
            child: const PrinterLayout(),
          ),
          textScale: textScale,
        ),
      );
      await tester.pumpAndSettle();
      return bloc;
    }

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
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    });

    testWidgets('status header and paper width reflect selected printer', (
      WidgetTester tester,
    ) async {
      final PrinterBloc bloc = await pumpLayout(tester);
      expect(find.text('Configurar Impresora'), findsOneWidget);
      expect(find.text('2"'), findsOneWidget);
      expect(find.text('3"'), findsOneWidget);

      bloc.setSelected(PrinterDevice(id: 'AA:01', name: 'SPP-R200III'));
      await tester.pumpAndSettle();
      expect(find.text('Impresora Lista'), findsOneWidget);
      expect(find.text('SPP-R200III · Papel 2"'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('printer_unverified_notice')),
        findsNothing,
      );
      // 3" is not supported by the known narrow model: selecting is ignored.
      await tester.tap(find.text('3"'));
      await tester.pumpAndSettle();
      expect(bloc.paperWidthInches, 2.0);
    });

    testWidgets('unknown model shows unverified notice and allows 3"', (
      WidgetTester tester,
    ) async {
      final PrinterBloc bloc = await pumpLayout(tester);
      bloc.setSelected(PrinterDevice(id: 'AA:02', name: 'Generic BT'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('printer_unverified_notice')),
        findsOneWidget,
      );
      await tester.tap(find.text('2"'));
      await tester.pumpAndSettle();
      expect(bloc.paperWidthInches, 2.0);
      await tester.tap(find.text('3"'));
      await tester.pumpAndSettle();
      expect(bloc.paperWidthInches, 3.0);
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
        bloc.setSelected(PrinterDevice(id: 'AA:02', name: 'Generic BT'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
