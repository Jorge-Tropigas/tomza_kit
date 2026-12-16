import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tomza_kit/ui/components/tomza_button.dart';

enum CustomDialogType { error, warning, info, success }

class DialogAction {
  const DialogAction({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isPrimary = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool isPrimary;
}

class CustomDialog extends StatelessWidget {
  const CustomDialog({
    super.key,
    required this.title,
    required this.description,
    required this.type,
    required this.onAccept,
    this.actions,
    this.errorColor,
    this.warningColor,
    this.infoColor,
    this.successColor,
    this.acceptLabel = 'Aceptar',
  });

  final String title;
  final String description;
  final CustomDialogType type;
  final VoidCallback onAccept;
  final List<DialogAction>? actions;

  final Color? errorColor;
  final Color? warningColor;
  final Color? infoColor;
  final Color? successColor;

  final String acceptLabel;

  static const double _dialogRadius = 16;
  static const double _iconSize = 72;

  IconData _getIcon() {
    switch (type) {
      case CustomDialogType.error:
        return Icons.close_rounded;
      case CustomDialogType.warning:
        return Icons.warning_amber_rounded;
      case CustomDialogType.info:
        return Icons.info_outline_rounded;
      case CustomDialogType.success:
        return Icons.check_rounded;
    }
  }

  Color _baseColor(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    switch (type) {
      case CustomDialogType.error:
        return errorColor ?? scheme.error;
      case CustomDialogType.warning:
        return warningColor ?? scheme.primary;
      case CustomDialogType.info:
        return infoColor ?? scheme.primary;
      case CustomDialogType.success:
        return successColor ?? scheme.primary;
    }
  }

  Color _foregroundColor(Color background) {
    return background.computeLuminance() > 0.179 ? Colors.black : Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = _baseColor(context);

    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          child: Stack(
            alignment: Alignment.topCenter,
            clipBehavior: Clip.none,
            children: [
              // Dialog surface.
              Padding(
                padding: const EdgeInsets.only(top: _iconSize / 2),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(24, 52, 24, 24),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(_dialogRadius),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Title.
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.gabarito(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                          height: 1.2,
                          letterSpacing: -0.4,
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Description.
                      Text(
                        description,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.gabarito(
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                          color: scheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Dialog actions.
                      _buildActions(context, base),
                    ],
                  ),
                ),
              ),

              // Floating status icon.
              Positioned(top: 0, child: _buildStatusIcon(context, base)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusIcon(BuildContext context, Color baseColor) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: _iconSize,
      height: _iconSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: baseColor,
        shape: BoxShape.circle,
        border: Border.all(color: scheme.surface, width: 6),
      ),
      child: Icon(_getIcon(), color: _foregroundColor(baseColor), size: 32),
    );
  }

  Widget _buildActions(BuildContext context, Color baseColor) {
    final items = actions;

    // Default action.
    if (items == null || items.isEmpty) {
      return _buildButton(
        context,
        action: DialogAction(
          label: acceptLabel,
          onPressed: onAccept,
          isPrimary: true,
        ),
        isPrimary: true,
        baseColor: baseColor,
        expand: true,
      );
    }

    final explicitPrimaryIndex = items.indexWhere((action) => action.isPrimary);
    final primaryIndex = explicitPrimaryIndex >= 0
        ? explicitPrimaryIndex
        : items.length - 1;

    // Single custom action.
    if (items.length == 1) {
      return _buildButton(
        context,
        action: items.first,
        isPrimary: true,
        baseColor: baseColor,
        expand: true,
      );
    }

    // Responsive multiple actions.
    return OverflowBar(
      alignment: MainAxisAlignment.center,
      overflowAlignment: OverflowBarAlignment.center,
      spacing: 12,
      overflowSpacing: 8,
      children: List.generate(items.length, (index) {
        return _buildButton(
          context,
          action: items[index],
          isPrimary: index == primaryIndex,
          baseColor: baseColor,
        );
      }),
    );
  }

  Widget _buildButton(
    BuildContext context, {
    required DialogAction action,
    required bool isPrimary,
    required Color baseColor,
    bool expand = false,
  }) {
    final scheme = Theme.of(context).colorScheme;

    if (isPrimary) {
      return TomzaPrimaryButton(
        label: action.label,
        onPressed: action.onPressed,
        icon: action.icon,
        color: baseColor,
        textColor: _foregroundColor(baseColor),
        expand: expand,
        fontWeight: FontWeight.w600,
        fontSize: 15,
      );
    }

    return TomzaTextButton(
      label: action.label,
      onPressed: action.onPressed,
      icon: action.icon,
      textColor: scheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
      fontSize: 15,
    );
  }
}
