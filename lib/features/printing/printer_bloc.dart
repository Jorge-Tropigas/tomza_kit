import 'dart:developer' as dev;
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';

import 'printer_bloc_config.dart';
import 'printer_compatibility.dart';
import 'printer_device.dart';
import 'printer_service.dart';
import 'widgets/printer_selection_dialog.dart';

enum PrinterDocKind { invoice, record }

class PrinterDocument {
  final String name;
  final Uint8List bytes;

  final double? _explicitPaperWidthInches;

  /// Paper width explicitly given for this document, or null when omitted.
  /// Only an explicit value takes precedence over
  /// [PrinterArguments.paperWidthInches]; a fallback never does.
  double? get explicitPaperWidthInches => _explicitPaperWidthInches;

  /// Paper width this document was rendered for (2" or 3" rolls): the
  /// explicit value, or [PrinterBlocConfig.paperWidthInches] when omitted.
  /// To get the width the printer module actually uses, call
  /// [PrinterArguments.resolvePaperWidthInches].
  double get paperWidthInches =>
      _explicitPaperWidthInches ?? PrinterBlocConfig.paperWidthInches;

  PrinterDocument({
    required this.name,
    required this.bytes,
    double? paperWidthInches,
  }) : _explicitPaperWidthInches = paperWidthInches;
}

typedef PrinterPrintCallback = Future<bool> Function({
  required Uint8List pdfBytes,
  required String macAddress,
  required int dpi,
  required double paperWidthInches,
});

class PrinterArguments {
  final List<PrinterDocument> documents;
  final PrinterPrintCallback? onPrint;
  final VoidCallback? onTapBack;
  final VoidCallback? onSuccessPrint;
  final String? backConfirmationTitle;
  final String? backConfirmationDescription;
  final Widget Function(BuildContext context, Uint8List pdfBytes)?
  pdfViewerBuilder;
  final String? namePrinterDoc;
  final String? namePrinterDoc2;

  final double? _explicitPaperWidthInches;

  /// Ancho de papel explícito en pulgadas (2 o 3), o null si la app no lo
  /// indicó.
  double? get explicitPaperWidthInches => _explicitPaperWidthInches;

  /// Ancho de papel en pulgadas (2 o 3). Cuando se omite, usa el valor por
  /// defecto de [PrinterBlocConfig.paperWidthInches].
  double get paperWidthInches =>
      _explicitPaperWidthInches ?? PrinterBlocConfig.paperWidthInches;

  /// Single source of truth for the paper width required to print [document]
  /// (or the first document when null). Precedence:
  /// 1. an explicit [PrinterDocument.paperWidthInches] (the width that PDF
  ///    was rendered for),
  /// 2. an explicit [PrinterArguments.paperWidthInches],
  /// 3. [PrinterBlocConfig.paperWidthInches] as the fallback.
  /// A default value never overrides an explicit one.
  double resolvePaperWidthInches([PrinterDocument? document]) {
    final PrinterDocument? doc =
        document ?? (documents.isEmpty ? null : documents.first);
    return doc?.explicitPaperWidthInches ??
        _explicitPaperWidthInches ??
        PrinterBlocConfig.paperWidthInches;
  }

  /// True when [document] and these arguments both state a width explicitly
  /// and they differ. The document's width wins (its PDF was rendered for it);
  /// nothing is resized.
  bool hasPaperWidthConflict(PrinterDocument document) =>
      document.explicitPaperWidthInches != null &&
      _explicitPaperWidthInches != null &&
      document.explicitPaperWidthInches != _explicitPaperWidthInches;

  @Deprecated('Use documents instead')
  final Uint8List? documentBytes;
  @Deprecated('Use documents instead')
  final Uint8List? recordBytes;
  @Deprecated('Use onTapBack instead')
  final VoidCallback? onTap;

  PrinterArguments({
    List<PrinterDocument>? documents,
    this.onPrint,
    this.onTapBack,
    this.onSuccessPrint,
    this.backConfirmationTitle,
    this.backConfirmationDescription,
    this.pdfViewerBuilder,
    this.documentBytes,
    this.recordBytes,
    this.onTap,
    this.namePrinterDoc,
    this.namePrinterDoc2,
    double? paperWidthInches,
  }) : _explicitPaperWidthInches = paperWidthInches,
       documents =
           documents ??
           [
             if (documentBytes != null && documentBytes.isNotEmpty)
               PrinterDocument(
                 name: namePrinterDoc ?? 'Factura',
                 bytes: documentBytes,
                 paperWidthInches: paperWidthInches,
               ),
             if (recordBytes != null && recordBytes.isNotEmpty)
               PrinterDocument(
                 name: namePrinterDoc2 ?? 'Constancia',
                 bytes: recordBytes,
                 paperWidthInches: paperWidthInches,
               ),
           ];
}

class PrinterBloc extends ChangeNotifier {
  final PrinterArguments printerArgs;
  final PrinterService _svc;

  PrinterBloc({required this.printerArgs, PrinterService? printerService})
    : _svc = printerService ?? PrinterService() {
    if (printerArgs.documents.isNotEmpty) {
      _selectedDocument = printerArgs.documents.first;
    }
    for (final PrinterDocument d in printerArgs.documents) {
      if (printerArgs.hasPaperWidthConflict(d)) {
        dev.log(
          '[PrinterBloc] "${d.name}" requests ${d.explicitPaperWidthInches}" '
          'but PrinterArguments requests ${printerArgs.explicitPaperWidthInches}"; '
          'the document width wins.',
        );
      }
    }
    _init();
  }

  PrinterDocument? _selectedDocument;
  PrinterDocument? get selectedDocument => _selectedDocument;

  Uint8List? get pdfBytes => _selectedDocument?.bytes;

  /// Paper width used to print: always [requiredPaperWidthInches].
  double get paperWidthInches => requiredPaperWidthInches;

  List<double> get supportedPaperWidthsInches =>
      PrinterBlocConfig.supportedPaperWidthsInches;

  /// Paper width (inches) the consuming app requires for the current
  /// document, resolved in one place by
  /// [PrinterArguments.resolvePaperWidthInches]. Read-only for the end user;
  /// selecting a printer never changes it.
  double get requiredPaperWidthInches =>
      printerArgs.resolvePaperWidthInches(_selectedDocument);

  bool _isCompatibleDevice(PrinterDevice d, [double? widthInches]) =>
      PrinterBlocConfig.isCompatibleWithPaperWidth(
        d.name,
        widthInches ?? requiredPaperWidthInches,
      );

  /// Why [d] cannot print at [widthInches], or null when it can.
  String? _widthError(PrinterDevice d, double widthInches) =>
      !_isCompatibleDevice(d, widthInches)
      ? _incompatibleMessage(d, widthInches)
      : PrinterCompatibility.forDeviceName(d.name).paperWidthError(widthInches);

  static String _incompatibleMessage(PrinterDevice d, double widthInches) =>
      'La impresora "${d.name}" no es compatible con papel de '
      '${widthInches == widthInches.roundToDouble() ? widthInches.toInt() : widthInches} '
      'pulgadas.';

  /// Paired printers offered for [requiredPaperWidthInches] (2" -> SPP-R200III,
  /// 3" -> SPP-R310). Unrelated Bluetooth devices are not included.
  List<PrinterDevice> get compatiblePairedDevices => List.unmodifiable(
    _paired.where((PrinterDevice d) => _isCompatibleDevice(d)),
  );

  /// True when a compatible printer is selected and nothing is running.
  bool get canPrint {
    final PrinterDevice? device = _selected;
    if (_busy || device == null) return false;
    return _isCompatibleDevice(device) &&
        (compatibility?.supportsPaperWidth(requiredPaperWidthInches) ?? false);
  }

  /// Compatibility profile of the selected printer, or null if none selected.
  PrinterCompatibility? get compatibility => _selected == null
      ? null
      : PrinterCompatibility.forDeviceName(_selected!.name);

  /// No-op, kept for source compatibility. The paper width is dictated by the
  /// consuming app ([PrinterArguments]/[PrinterDocument]) and cannot be
  /// changed by the end user.
  @Deprecated('The paper width is set by PrinterArguments / PrinterDocument')
  void setPaperWidthInches(double widthInches) {}

  bool _disposed = false;

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  // Compatibility getter/setter for legacy enum-based docKind
  PrinterDocKind get docKind {
    if (_selectedDocument != null) {
      if (_selectedDocument!.name.toLowerCase().contains('constancia') ||
          _selectedDocument!.name.toLowerCase().contains('record')) {
        return PrinterDocKind.record;
      }
    }
    return PrinterDocKind.invoice;
  }

  bool get hasInvoice => printerArgs.documents.any(
    (d) =>
        d.name.toLowerCase().contains('factura') ||
        d.name.toLowerCase().contains('invoice'),
  );

  bool get hasRecord => printerArgs.documents.any(
    (d) =>
        d.name.toLowerCase().contains('constancia') ||
        d.name.toLowerCase().contains('record'),
  );

  void setDocKind(PrinterDocKind kind) {
    final String lookFor = kind == PrinterDocKind.record
        ? 'constancia'
        : 'factura';
    try {
      final doc = printerArgs.documents.firstWhere(
        (d) =>
            d.name.toLowerCase().contains(lookFor) ||
            (kind == PrinterDocKind.record
                ? d.name.toLowerCase().contains('record')
                : d.name.toLowerCase().contains('invoice')),
      );
      setSelectedDocument(doc);
    } catch (_) {
      // If not found by name, fallback to index
      if (kind == PrinterDocKind.invoice && printerArgs.documents.isNotEmpty) {
        setSelectedDocument(printerArgs.documents.first);
      } else if (kind == PrinterDocKind.record &&
          printerArgs.documents.length > 1) {
        setSelectedDocument(printerArgs.documents[1]);
      }
    }
  }

  void setSelectedDocument(PrinterDocument doc) {
    if (_selectedDocument == doc) return;
    _selectedDocument = doc;
    // The required width follows the document; a printer that can't take it
    // is no longer a valid selection.
    final PrinterDevice? current = _selected;
    if (current != null && !_isCompatibleDevice(current)) _selected = null;
    notifyListeners();
  }

  // Estado de UI / errores
  bool _busy = false;
  bool get busy => _busy;
  String? _error;
  String? get error => _error;

  void _setBusy(bool v) {
    _busy = v;
    notifyListeners();
  }

  void _setError(String? e) {
    _error = e;
    notifyListeners();
  }

  // Impresoras emparejadas y selección
  List<PrinterDevice> _paired = <PrinterDevice>[];
  List<PrinterDevice> get pairedDevices => List.unmodifiable(_paired);
  PrinterDevice? _selected;
  PrinterDevice? get selected => _selected;
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();
  int? _androidSdkIntCache;

  void _setPaired(List<PrinterDevice> list) {
    _paired = list;
    // Don't drop the selection while a job is running: the job already holds
    // its target device and the selection must stay consistent with it.
    if (!_printing &&
        _selected != null &&
        !_paired.any((PrinterDevice p) => p.id == _selected!.id)) {
      _selected = null;
    }
    notifyListeners();
  }

  /// Selects [dev]. A printer that is not compatible with
  /// [requiredPaperWidthInches] is rejected (error set, selection unchanged);
  /// selecting a printer never changes the required paper width.
  void setSelected(PrinterDevice? dev) {
    if (dev != null && !_isCompatibleDevice(dev)) {
      _error = _incompatibleMessage(dev, requiredPaperWidthInches);
      notifyListeners();
      return;
    }
    _selected = dev;
    notifyListeners();
  }

  Future<void> _init() => discoverPairedPrinters();

  // True while a print job runs; guards re-entrancy. Separate from [_busy]
  // because discovery (also run during a print) toggles [_busy].
  bool _printing = false;

  /// Auto-picks the first paired printer compatible with
  /// [requiredPaperWidthInches] when none is selected.
  Future<void> _autoSelectPairedPrinter() async {
    if (_selected != null) return;
    if (_paired.isEmpty) await discoverPairedPrinters();
    final List<PrinterDevice> candidates = compatiblePairedDevices;
    if (candidates.isEmpty) return;
    _selected = candidates.first;
  }

  Future<bool> _ensureBluetoothPerms() async {
    try {
      final List<Permission> perms = await _bluetoothPermissionsByApi();
      if (perms.isEmpty) {
        return true;
      }
      final Map<Permission, PermissionStatus> results = await perms.request();
      final bool allGranted = perms.every(
        (Permission permission) => results[permission]?.isGranted ?? false,
      );
      if (!allGranted) {
        final bool anyPermanentlyDenied = perms.any(
          (Permission permission) =>
              results[permission]?.isPermanentlyDenied ??
              results[permission]?.isRestricted ??
              false,
        );
        if (anyPermanentlyDenied) {
          await openAppSettings();
        }
      }
      return allGranted;
    } catch (e) {
      dev.log('[PrinterBloc] Bluetooth permission error: $e');
      return false;
    }
  }

  Future<void> discoverPairedPrinters() async {
    _setBusy(true);
    if (!_printing) _setError(null);
    try {
      if (!await _ensureBluetoothPerms()) {
        _setPaired(<PrinterDevice>[]);
        _setError('Permisos de Bluetooth no concedidos');
        return;
      }
      final List<PrinterDeviceInfo> bonded = await _svc.getPairedDevices();
      final List<PrinterDevice> list = bonded
          .map(
            (PrinterDeviceInfo d) => PrinterDevice(id: d.address, name: d.name),
          )
          .toList();
      _setPaired(list);
    } catch (e) {
      _setError('Error listando impresoras: $e');
      _setPaired(<PrinterDevice>[]);
    } finally {
      _setBusy(_printing);
    }
  }

  Future<List<Permission>> _bluetoothPermissionsByApi() async {
    if (!Platform.isAndroid) {
      return <Permission>[Permission.bluetooth];
    }
    final int sdkInt = await _androidSdkInt();
    if (sdkInt >= 31) {
      return <Permission>[
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.bluetoothAdvertise,
      ];
    }
    return <Permission>[Permission.bluetooth, Permission.locationWhenInUse];
  }

  Future<int> _androidSdkInt() async {
    if (_androidSdkIntCache != null) {
      return _androidSdkIntCache!;
    }
    try {
      final AndroidDeviceInfo info = await _deviceInfo.androidInfo;
      _androidSdkIntCache = info.version.sdkInt;
    } catch (_) {
      _androidSdkIntCache = -1;
    }
    return _androidSdkIntCache!;
  }

  Future<void> openBluetooth() async {
    try {
      final bool granted = await _ensureBluetoothPerms();
      if (!granted) {
        _setError('Permisos de Bluetooth requeridos');
        return;
      }

      final bool enabled = await _svc.isBluetoothEnabled();
      if (!enabled) {
        await openAppSettings();
      }
    } catch (e) {
      await openAppSettings();
    }
  }

  Future<void> showSelectDialog(BuildContext context) async {
    if (_paired.isEmpty) await discoverPairedPrinters();
    if (!context.mounted) return;

    final PrinterDevice? chosen = await PrinterSelectionDialog.show(
      context,
      devices: () => compatiblePairedDevices,
      selected: _selected,
      requiredPaperWidthInches: requiredPaperWidthInches,
      isBusy: () => _busy,
      listenable: this,
      onSearchAgain: () async {
        await openBluetooth();
        await discoverPairedPrinters();
      },
    );
    if (chosen != null) setSelected(chosen);
  }

  /// Prints [selectedDocument]. [widthIn] is an explicit programmatic override; when omitted, the
  /// width resolved by [PrinterArguments.resolvePaperWidthInches]
  /// ([requiredPaperWidthInches]) is used.
  ///
  /// Returns false without side effects if another print is already running.
  /// The width is validated against [compatibility] before anything is sent
  /// (also when [PrinterArguments.onPrint] is provided).
  Future<bool> printCurrentDocument({
    int dpi = PrinterBlocConfig.optimalDpi,
    double? widthIn,
  }) async {
    if (_printing) return false;
    _printing = true;
    _setBusy(true);
    _setError(null);
    try {
      await _autoSelectPairedPrinter();
      final PrinterDevice? device = _selected;
      final String? addr = device?.id;
      if (addr == null || addr.isEmpty) {
        _setError('Seleccione una impresora BIXOLON emparejada');
        return false;
      }

      final Uint8List? bytes = pdfBytes;
      if (bytes == null || bytes.isEmpty) {
        _setError('Documento actual no disponible para imprimir.');
        return false;
      }

      final double effectiveWidthIn = widthIn ?? requiredPaperWidthInches;
      final String? widthError = _widthError(device!, effectiveWidthIn);
      if (widthError != null) {
        _setError(widthError);
        return false;
      }

      // Delegate the actual print job if custom callback is provided
      if (printerArgs.onPrint != null) {
        final bool success = await printerArgs.onPrint!(
          pdfBytes: bytes,
          macAddress: addr,
          dpi: dpi,
          paperWidthInches: effectiveWidthIn,
        );
        if (!success) {
          _setError('Error imprimiendo documento');
        }
        return success;
      }

      // Fallback to default PrinterService method channel sequence
      final bool connected = await _svc.connect(addr);
      if (!connected) {
        _setError('Error al conectar con ${device.name}');
        return false;
      }

      final bool ok;
      try {
        final int maxWidthDots = PrinterBlocConfig.dotsForPaperWidth(
          effectiveWidthIn,
          dpi: dpi,
        );
        ok = await _svc.printPdf(bytes, maxWidth: maxWidthDots);
      } finally {
        await _svc.disconnect();
      }
      if (!ok) {
        _setError('Error al imprimir con ${device.name}');
      }
      return ok;
    } catch (e) {
      _setError('Error al imprimir: $e');
      return false;
    } finally {
      _printing = false;
      _setBusy(false);
    }
  }

  /// Prints every document in [documents] (defaults to [printerArgs.documents])
  /// back-to-back over a single Bluetooth connection, so the printer receives
  /// them as one queued run instead of requiring a manual document switch +
  /// tap per document. Stops at the first failure. [widthIn] overrides the
  /// paper width for the whole run; when omitted, [paperWidthInches] is used.
  ///
  /// Returns false without side effects if another print is already running.
  /// The width is validated against [compatibility] before connecting or
  /// calling [PrinterArguments.onPrint].
  Future<bool> printAllDocuments({
    List<PrinterDocument>? documents,
    int dpi = PrinterBlocConfig.optimalDpi,
    double? widthIn,
  }) async {
    if (_printing) return false;
    _printing = true;
    final List<PrinterDocument> docs = documents ?? printerArgs.documents;
    _setBusy(true);
    _setError(null);
    try {
      if (docs.isEmpty) {
        _setError('No hay documentos para imprimir.');
        return false;
      }

      await _autoSelectPairedPrinter();
      final PrinterDevice? device = _selected;
      final String? addr = device?.id;
      if (addr == null || addr.isEmpty) {
        _setError('Seleccione una impresora BIXOLON emparejada');
        return false;
      }

      // Every document must resolve to the same width: nothing is silently
      // resized to fit.
      final Set<double> docWidths = docs
          .map(printerArgs.resolvePaperWidthInches)
          .toSet();
      if (widthIn == null && docWidths.length > 1) {
        _setError(
          'Los documentos requieren distintos anchos de papel; '
          'imprímalos por separado.',
        );
        return false;
      }
      final double effectiveWidthIn = widthIn ?? docWidths.first;
      final String? widthError = _widthError(device!, effectiveWidthIn);
      if (widthError != null) {
        _setError(widthError);
        return false;
      }

      // Delegate to the custom callback if provided. Its signature only
      // accepts one document at a time, so it's invoked once per document.
      if (printerArgs.onPrint != null) {
        for (final PrinterDocument doc in docs) {
          if (doc.bytes.isEmpty) continue;
          final bool success = await printerArgs.onPrint!(
            pdfBytes: doc.bytes,
            macAddress: addr,
            dpi: dpi,
            paperWidthInches: effectiveWidthIn,
          );
          if (!success) {
            _setError('Error imprimiendo "${doc.name}"');
            return false;
          }
        }
        return true;
      }

      // Fallback to the default PrinterService method channel sequence.
      // Connects once and reuses the same socket for every document instead
      // of reconnecting per document.
      final bool connected = await _svc.connect(addr);
      if (!connected) {
        _setError('Error al conectar con ${device.name}');
        return false;
      }
      try {
        final int maxWidthDots = PrinterBlocConfig.dotsForPaperWidth(
          effectiveWidthIn,
          dpi: dpi,
        );
        for (final PrinterDocument doc in docs) {
          if (doc.bytes.isEmpty) continue;
          final bool ok = await _svc.printPdf(
            doc.bytes,
            maxWidth: maxWidthDots,
          );
          if (!ok) {
            _setError('Error al imprimir "${doc.name}" con ${device.name}');
            return false;
          }
        }
        return true;
      } finally {
        await _svc.disconnect();
      }
    } catch (e) {
      _setError('Error al imprimir: $e');
      return false;
    } finally {
      _printing = false;
      _setBusy(false);
    }
  }
}
