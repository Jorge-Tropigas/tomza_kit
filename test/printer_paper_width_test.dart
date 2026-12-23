import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomza_kit/tomza_kit.dart';

/// Records what would reach the native side.
class _FakeService extends PrinterService {
  _FakeService(this.paired);

  final List<PrinterDeviceInfo> paired;
  final List<int> printedMaxWidths = <int>[];
  int connects = 0;
  int disconnects = 0;

  @override
  Future<List<PrinterDeviceInfo>> getPairedDevices() async => paired;

  @override
  Future<bool> connect(String macAddress) async {
    connects++;
    return true;
  }

  @override
  Future<void> disconnect() async => disconnects++;

  @override
  Future<bool> printPdf(
    Uint8List pdfBytes, {
    int maxWidth = 544,
    int feedLines = 4,
  }) async {
    printedMaxWidths.add(maxWidth);
    return true;
  }
}

final Uint8List _pdf = Uint8List.fromList(<int>[1, 2, 3]);

PrinterDeviceInfo _info(String name, String mac) =>
    PrinterDeviceInfo(name: name, address: mac);

final List<PrinterDeviceInfo> _allPrinters = <PrinterDeviceInfo>[
  _info('SPP-R200III', 'AA:00:00:00:00:02'),
  _info('SPP-R310', 'AA:00:00:00:00:03'),
  _info('JBL Speaker', 'AA:00:00:00:00:99'),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // Grant every Bluetooth permission request.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter.baseflow.com/permissions/methods'),
          (MethodCall call) async {
            if (call.method == 'requestPermissions') {
              return <int, int>{
                for (final Object? p in call.arguments as List<Object?>)
                  p! as int: 1,
              };
            }
            return null;
          },
        );
  });

  group('paper width resolution', () {
    test('args 2.0, document width omitted -> 2.0', () {
      final PrinterArguments a = PrinterArguments(
        paperWidthInches: 2.0,
        documents: <PrinterDocument>[PrinterDocument(name: 'F', bytes: _pdf)],
      );
      expect(a.documents.first.explicitPaperWidthInches, isNull);
      expect(a.resolvePaperWidthInches(a.documents.first), 2.0);
      expect(a.resolvePaperWidthInches(), 2.0);
    });

    test('args 3.0, document width omitted -> 3.0', () {
      final PrinterArguments a = PrinterArguments(
        paperWidthInches: 3.0,
        documents: <PrinterDocument>[PrinterDocument(name: 'F', bytes: _pdf)],
      );
      expect(a.resolvePaperWidthInches(), 3.0);
    });

    test('explicit document width, no argument width -> document width', () {
      final PrinterArguments a = PrinterArguments(
        documents: <PrinterDocument>[
          PrinterDocument(name: 'F', bytes: _pdf, paperWidthInches: 2.0),
        ],
      );
      expect(a.explicitPaperWidthInches, isNull);
      expect(a.resolvePaperWidthInches(), 2.0);
    });

    test('argument/document conflict: document wins and is flagged', () {
      final PrinterArguments a = PrinterArguments(
        paperWidthInches: 2.0,
        documents: <PrinterDocument>[
          PrinterDocument(name: 'F', bytes: _pdf, paperWidthInches: 3.0),
          PrinterDocument(name: 'C', bytes: _pdf, paperWidthInches: 2.0),
        ],
      );
      expect(a.hasPaperWidthConflict(a.documents[0]), isTrue);
      expect(a.resolvePaperWidthInches(a.documents[0]), 3.0);
      expect(a.hasPaperWidthConflict(a.documents[1]), isFalse);
      expect(a.resolvePaperWidthInches(a.documents[1]), 2.0);
    });

    test('legacy documentBytes honors the argument width', () {
      final PrinterArguments a = PrinterArguments(
        // ignore: deprecated_member_use_from_same_package
        documentBytes: _pdf,
        paperWidthInches: 2.0,
      );
      expect(a.documents.single.name, 'Factura');
      expect(a.resolvePaperWidthInches(a.documents.single), 2.0);
    });

    test('legacy recordBytes honors the argument width', () {
      final PrinterArguments a = PrinterArguments(
        // ignore: deprecated_member_use_from_same_package
        recordBytes: _pdf,
        paperWidthInches: 2.0,
      );
      expect(a.documents.single.name, 'Constancia');
      expect(a.resolvePaperWidthInches(a.documents.single), 2.0);
    });

    test('nothing explicit -> existing default fallback (3.0 unchanged)', () {
      final PrinterArguments a = PrinterArguments(
        // ignore: deprecated_member_use_from_same_package
        documentBytes: _pdf,
      );
      expect(a.explicitPaperWidthInches, isNull);
      expect(a.documents.single.explicitPaperWidthInches, isNull);
      expect(a.resolvePaperWidthInches(), PrinterBlocConfig.paperWidthInches);
      expect(PrinterBlocConfig.paperWidthInches, 3.0);
      expect(a.paperWidthInches, 3.0);
      expect(a.documents.single.paperWidthInches, 3.0);
    });
  });

  group('PrinterBloc with the resolved width', () {
    late _FakeService service;

    Future<PrinterBloc> makeBloc(
      PrinterArguments args, {
      List<PrinterDeviceInfo>? paired,
    }) async {
      service = _FakeService(paired ?? _allPrinters);
      final PrinterBloc bloc = PrinterBloc(
        printerArgs: args,
        printerService: service,
      );
      addTearDown(bloc.dispose);
      // Wait for the constructor's discovery to finish.
      for (
        int i = 0;
        i < 20 && (bloc.busy || bloc.pairedDevices.isEmpty);
        i++
      ) {
        await pumpEventQueue();
      }
      return bloc;
    }

    PrinterArguments args2({PrinterPrintCallback? onPrint, int docs = 1}) =>
        PrinterArguments(
          paperWidthInches: 2.0,
          onPrint: onPrint,
          documents: <PrinterDocument>[
            for (int i = 0; i < docs; i++)
              PrinterDocument(name: 'Doc $i', bytes: _pdf),
          ],
        );

    test('2" request filters to SPP-R200III only', () async {
      final PrinterBloc bloc = await makeBloc(args2());
      expect(bloc.requiredPaperWidthInches, 2.0);
      expect(bloc.paperWidthInches, 2.0);
      expect(bloc.compatiblePairedDevices.map((d) => d.name), <String>[
        'SPP-R200III',
      ]);
    });

    test('3" request filters to SPP-R310 only', () async {
      final PrinterBloc bloc = await makeBloc(
        PrinterArguments(
          paperWidthInches: 3.0,
          documents: <PrinterDocument>[PrinterDocument(name: 'F', bytes: _pdf)],
        ),
      );
      expect(bloc.requiredPaperWidthInches, 3.0);
      expect(bloc.compatiblePairedDevices.map((d) => d.name), <String>[
        'SPP-R310',
      ]);
    });

    test('selecting a printer never changes the required width', () async {
      final PrinterBloc bloc = await makeBloc(args2());
      bloc.setSelected(
        PrinterDevice(id: 'AA:00:00:00:00:02', name: 'SPP-R200III'),
      );
      expect(bloc.selected, isNotNull);
      expect(bloc.requiredPaperWidthInches, 2.0);
      expect(bloc.canPrint, isTrue);
    });

    test('an incompatible printer cannot be selected', () async {
      final PrinterBloc bloc = await makeBloc(args2());
      bloc.setSelected(
        PrinterDevice(id: 'AA:00:00:00:00:03', name: 'SPP-R310'),
      );
      expect(bloc.selected, isNull);
      expect(bloc.error, contains('no es compatible'));
      expect(bloc.requiredPaperWidthInches, 2.0);
      expect(bloc.canPrint, isFalse);
    });

    test(
      'switching to a document needing another width invalidates it',
      () async {
        final PrinterBloc bloc = await makeBloc(
          PrinterArguments(
            documents: <PrinterDocument>[
              PrinterDocument(
                name: 'Doc 2in',
                bytes: _pdf,
                paperWidthInches: 2.0,
              ),
              PrinterDocument(
                name: 'Doc 3in',
                bytes: _pdf,
                paperWidthInches: 3.0,
              ),
            ],
          ),
          paired: _allPrinters,
        );
        bloc.setSelected(
          PrinterDevice(id: 'AA:00:00:00:00:02', name: 'SPP-R200III'),
        );
        expect(bloc.selected, isNotNull);
        bloc.setSelectedDocument(bloc.printerArgs.documents[1]);
        expect(bloc.requiredPaperWidthInches, 3.0);
        expect(bloc.selected, isNull);
        expect(bloc.canPrint, isFalse);
      },
    );

    test('PrinterPrintCallback receives the resolved 2" width', () async {
      final List<double> widths = <double>[];
      final PrinterBloc bloc = await makeBloc(
        args2(
          onPrint:
              ({
                required Uint8List pdfBytes,
                required String macAddress,
                required int dpi,
                required double paperWidthInches,
              }) async {
                widths.add(paperWidthInches);
                return true;
              },
        ),
      );
      bloc.setSelected(
        PrinterDevice(id: 'AA:00:00:00:00:02', name: 'SPP-R200III'),
      );
      expect(await bloc.printCurrentDocument(), isTrue);
      expect(widths, <double>[2.0]);
    });

    test('PrinterPrintCallback receives the resolved 3" width', () async {
      final List<double> widths = <double>[];
      final PrinterBloc bloc = await makeBloc(
        PrinterArguments(
          paperWidthInches: 3.0,
          onPrint:
              ({
                required Uint8List pdfBytes,
                required String macAddress,
                required int dpi,
                required double paperWidthInches,
              }) async {
                widths.add(paperWidthInches);
                return true;
              },
          documents: <PrinterDocument>[PrinterDocument(name: 'F', bytes: _pdf)],
        ),
      );
      bloc.setSelected(
        PrinterDevice(id: 'AA:00:00:00:00:03', name: 'SPP-R310'),
      );
      expect(await bloc.printCurrentDocument(), isTrue);
      expect(widths, <double>[3.0]);
    });

    test('native printing uses the dots of the resolved width', () async {
      final PrinterBloc bloc2 = await makeBloc(args2());
      bloc2.setSelected(
        PrinterDevice(id: 'AA:00:00:00:00:02', name: 'SPP-R200III'),
      );
      expect(await bloc2.printCurrentDocument(), isTrue);
      expect(service.printedMaxWidths, <int>[
        PrinterBlocConfig.dotsForPaperWidth(2.0),
      ]);
      expect(service.connects, 1);
      expect(service.disconnects, 1);

      final PrinterBloc bloc3 = await makeBloc(
        PrinterArguments(
          paperWidthInches: 3.0,
          documents: <PrinterDocument>[PrinterDocument(name: 'F', bytes: _pdf)],
        ),
      );
      bloc3.setSelected(
        PrinterDevice(id: 'AA:00:00:00:00:03', name: 'SPP-R310'),
      );
      expect(await bloc3.printCurrentDocument(), isTrue);
      expect(service.printedMaxWidths, <int>[
        PrinterBlocConfig.dotsForPaperWidth(3.0),
      ]);
    });

    test(
      'printAllDocuments passes the same width for every document',
      () async {
        final List<double> widths = <double>[];
        final PrinterBloc bloc = await makeBloc(
          args2(
            docs: 2,
            onPrint:
                ({
                  required Uint8List pdfBytes,
                  required String macAddress,
                  required int dpi,
                  required double paperWidthInches,
                }) async {
                  widths.add(paperWidthInches);
                  return true;
                },
          ),
        );
        bloc.setSelected(
          PrinterDevice(id: 'AA:00:00:00:00:02', name: 'SPP-R200III'),
        );
        expect(await bloc.printAllDocuments(), isTrue);
        expect(widths, <double>[2.0, 2.0]);
      },
    );

    test('printAllDocuments native uses the resolved width', () async {
      final PrinterBloc bloc = await makeBloc(args2(docs: 2));
      bloc.setSelected(
        PrinterDevice(id: 'AA:00:00:00:00:02', name: 'SPP-R200III'),
      );
      expect(await bloc.printAllDocuments(), isTrue);
      expect(service.printedMaxWidths, <int>[
        PrinterBlocConfig.dotsForPaperWidth(2.0),
        PrinterBlocConfig.dotsForPaperWidth(2.0),
      ]);
      expect(service.connects, 1);
    });

    test('mixed document widths are refused, not resized', () async {
      final List<double> widths = <double>[];
      final PrinterBloc bloc = await makeBloc(
        PrinterArguments(
          onPrint:
              ({
                required Uint8List pdfBytes,
                required String macAddress,
                required int dpi,
                required double paperWidthInches,
              }) async {
                widths.add(paperWidthInches);
                return true;
              },
          documents: <PrinterDocument>[
            PrinterDocument(name: 'A', bytes: _pdf, paperWidthInches: 2.0),
            PrinterDocument(name: 'B', bytes: _pdf, paperWidthInches: 3.0),
          ],
        ),
      );
      bloc.setSelected(
        PrinterDevice(id: 'AA:00:00:00:00:02', name: 'SPP-R200III'),
      );
      expect(await bloc.printAllDocuments(), isFalse);
      expect(bloc.error, contains('distintos anchos'));
      expect(widths, isEmpty);
      expect(service.printedMaxWidths, isEmpty);
    });

    test('an override that the printer cannot take is blocked', () async {
      final PrinterBloc bloc = await makeBloc(args2());
      bloc.setSelected(
        PrinterDevice(id: 'AA:00:00:00:00:02', name: 'SPP-R200III'),
      );
      expect(await bloc.printCurrentDocument(widthIn: 3.0), isFalse);
      expect(bloc.error, isNotNull);
      expect(service.printedMaxWidths, isEmpty);
    });

    test('auto-select only picks a compatible printer', () async {
      final PrinterBloc bloc = await makeBloc(
        args2(),
        paired: <PrinterDeviceInfo>[_info('SPP-R310', 'AA:00:00:00:00:03')],
      );
      expect(await bloc.printCurrentDocument(), isFalse);
      expect(bloc.selected, isNull);
      expect(service.printedMaxWidths, isEmpty);
    });

    test('setPaperWidthInches no longer changes the width', () async {
      final PrinterBloc bloc = await makeBloc(args2());
      // ignore: deprecated_member_use_from_same_package
      bloc.setPaperWidthInches(3.0);
      expect(bloc.requiredPaperWidthInches, 2.0);
    });
  });
}
