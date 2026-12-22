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

  /// Paper width this document was rendered for (2" or 3" rolls).
  /// Defaults to [PrinterBlocConfig.paperWidthInches].
  final double paperWidthInches;

  PrinterDocument({
    required this.name,
    required this.bytes,
    this.paperWidthInches = PrinterBlocConfig.paperWidthInches,
  });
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

  /// Ancho de papel inicial en pulgadas (2 o 3). Cuando se omite, usa el
  /// valor por defecto de [PrinterBlocConfig.paperWidthInches].
  final double paperWidthInches;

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
    this.paperWidthInches = PrinterBlocConfig.paperWidthInches,
  }) : documents =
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
    _paperWidthIn = printerArgs.paperWidthInches;
    if (printerArgs.documents.isNotEmpty) {
      _selectedDocument = printerArgs.documents.first;
    }
    _init();
  }

  PrinterDocument? _selectedDocument;
  PrinterDocument? get selectedDocument => _selectedDocument;

  Uint8List? get pdfBytes => _selectedDocument?.bytes;

  // Paper width currently used to print (2" or 3"). Defaults to the
  // selected document's own width, but can be overridden from the UI.
  double _paperWidthIn = PrinterBlocConfig.paperWidthInches;
  double get paperWidthInches => _paperWidthIn;

  List<double> get supportedPaperWidthsInches =>
      PrinterBlocConfig.supportedPaperWidthsInches;

  /// Paper width (inches) the consuming app requires for the current
  /// document. Read-only for the end user.
  double get requiredPaperWidthInches =>
      _selectedDocument?.paperWidthInches ?? printerArgs.paperWidthInches;

  /// Paired printers offered for [requiredPaperWidthInches] (2" -> SPP-R200III,
  /// 3" -> SPP-R310). Unrelated Bluetooth devices are not included.
  List<PrinterDevice> get compatiblePairedDevices => List.unmodifiable(
    _paired.where(
      (PrinterDevice d) => PrinterBlocConfig.isCompatibleWithPaperWidth(
        d.name,
        requiredPaperWidthInches,
      ),
    ),
  );

  /// True when a compatible printer is selected and nothing is running.
  bool get canPrint {
    final PrinterDevice? device = _selected;
    if (_busy || device == null) return false;
    return PrinterBlocConfig.isCompatibleWithPaperWidth(
          device.name,
          requiredPaperWidthInches,
        ) &&
        (compatibility?.supportsPaperWidth(_paperWidthIn) ?? false);
  }

  /// Compatibility profile of the selected printer, or null if none selected.
  PrinterCompatibility? get compatibility => _selected == null
      ? null
      : PrinterCompatibility.forDeviceName(_selected!.name);

  /// Sets the paper width. The request is silently ignored (no state change,
  /// no error) when [widthInches] is not in
  /// [PrinterBlocConfig.supportedPaperWidthsInches] or when the selected,
  /// recognised printer cannot feed it (see [compatibility]).
  void setPaperWidthInches(double widthInches) {
    if (_paperWidthIn == widthInches) return;
    if (!PrinterBlocConfig.supportedPaperWidthsInches.contains(widthInches)) {
      return;
    }
    if (!(compatibility?.supportsPaperWidth(widthInches) ?? true)) return;
    _paperWidthIn = widthInches;
    notifyListeners();
  }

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
    // Once a printer is selected, its detected/confirmed paper width takes
    // priority over the document's default so switching documents (e.g.
    // Factura <-> Constancia) doesn't undo a narrow-format correction (see
    // _selectDevice).
    if (_selected == null) {
      _paperWidthIn = doc.paperWidthInches;
    }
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

  void setSelected(PrinterDevice? dev) {
    _selectDevice(dev);
    notifyListeners();
  }

  // Applies [dev] as the selected printer and, when its Bluetooth name
  // matches a known narrow-format model (e.g. Bixolon SPP-R200III), corrects
  // the paper width to 2" so the print isn't scaled to fill a wider roll
  // than the printer can actually feed.
  void _selectDevice(PrinterDevice? dev) {
    _selected = dev;
    if (dev != null) {
      final double? detected = PrinterBlocConfig.detectPaperWidthInchesFromName(
        dev.name,
      );
      if (detected != null) _paperWidthIn = detected;
    }
  }

  Future<void> _init() => discoverPairedPrinters();

  // True while a print job runs; guards re-entrancy. Separate from [_busy]
  // because discovery (also run during a print) toggles [_busy].
  bool _printing = false;

  /// Auto-picks a paired printer when none is selected: prefers
  /// BIXOLON/SPP/SRP, otherwise the first paired one.
  Future<void> _autoSelectPairedPrinter() async {
    if (_selected != null) return;
    if (_paired.isEmpty) await discoverPairedPrinters();
    if (_paired.isEmpty) return;
    _selectDevice(
      _paired.firstWhere((PrinterDevice d) {
        final String n = d.name.toUpperCase();
        return n.contains('BIXOLON') || n.contains('SPP') || n.contains('SRP');
      }, orElse: () => _paired.first),
    );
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

  /// Prints [selectedDocument]. [widthIn] overrides the paper width for this
  /// print only (2" or 3"); when omitted, [paperWidthInches] is used, which
  /// in turn defaults to the selected document's own [PrinterDocument.paperWidthInches].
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

      final double effectiveWidthIn = widthIn ?? _paperWidthIn;
      final String? widthError = PrinterCompatibility.forDeviceName(
        device!.name,
      ).paperWidthError(effectiveWidthIn);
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

      final double effectiveWidthIn = widthIn ?? _paperWidthIn;
      final String? widthError = PrinterCompatibility.forDeviceName(
        device!.name,
      ).paperWidthError(effectiveWidthIn);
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
