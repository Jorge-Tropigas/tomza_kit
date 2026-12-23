import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'printer_bloc.dart';
import 'widgets/printer_layout.dart';

class PrinterPage extends StatelessWidget {
  const PrinterPage({super.key, required this.printerArgs});

  final PrinterArguments printerArgs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (printerArgs.onTapBack != null) {
          printerArgs.onTapBack!();
        } else if (printerArgs.onTap != null) {
          printerArgs.onTap!();
        } else {
          Navigator.of(context).pop();
        }
      },
      child: ChangeNotifierProvider<PrinterBloc>(
        create: (_) => PrinterBloc(printerArgs: printerArgs),
        child: Scaffold(
          backgroundColor: theme.colorScheme.surface,
          appBar: AppBar(
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary,
            elevation: 0,
            scrolledUnderElevation: 0,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
            ),
            title: Semantics(
              header: true,
              child: Text(
                'Impresión',
                style: GoogleFonts.gabarito(
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                  color: theme.colorScheme.onPrimary,
                ),
              ),
            ),
            centerTitle: true,
            leading: IconButton(
              tooltip: 'Volver',
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: theme.colorScheme.onPrimary,
              ),
              onPressed: () {
                if (printerArgs.onTapBack != null) {
                  printerArgs.onTapBack!();
                } else if (printerArgs.onTap != null) {
                  printerArgs.onTap!();
                } else {
                  Navigator.maybePop(context);
                }
              },
            ),
          ),
          body: const PrinterLayout(),
        ),
      ),
    );
  }
}
