import 'package:material_ui/material_ui.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.illustration,
    this.primaryAction,
    this.secondaryAction,
    this.illustrationSize = 88,
    this.maxWidth = 380,
  });

  final String title;
  final String message;

  final Widget? illustration;
  final EmptyAction? primaryAction;
  final EmptyAction? secondaryAction;

  final double illustrationSize;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final hasActions = primaryAction != null || secondaryAction != null;

    final content = Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            mainAxisSize: .min,
            mainAxisAlignment: .center,
            crossAxisAlignment: .center,
            children: [
              _buildIllustration(context),

              const SizedBox(height: 20),

              // Título
              Text(
                title,
                textAlign: .center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 20,
                  fontWeight: .w700,
                  color: colors.onSurface,
                  height: 1.25,
                  letterSpacing: -0.3,
                ),
              ),

              const SizedBox(height: 8),

              // Descripción
              Text(
                message,
                textAlign: .center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  fontWeight: .w400,
                  color: colors.onSurfaceVariant,
                  height: 1.5,
                ),
              ),

              // Acciones opcionales
              if (hasActions) ...[
                const SizedBox(height: 24),
                _buildActions(context),
              ],
            ],
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Permite utilizar el widget dentro de otros
        // contenedores que ya tienen desplazamiento.
        if (!constraints.hasBoundedHeight) {
          return content;
        }

        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: content,
          ),
        );
      },
    );
  }

  Widget _buildIllustration(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: illustrationSize,
      height: illustrationSize,
      padding: EdgeInsets.all(illustrationSize * 0.23),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.primary.withValues(alpha: 0.10)),
      ),
      child: IconTheme.merge(
        data: IconThemeData(color: colors.primary, size: 40),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: illustration ?? const Icon(Icons.inbox_outlined),
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );

    final textStyle = theme.textTheme.labelLarge?.copyWith(
      fontSize: 14,
      fontWeight: .w600,
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          // Acción principal
          if (primaryAction != null)
            FilledButton.icon(
              onPressed: primaryAction!.onPressed,
              icon: Icon(primaryAction!.icon, size: 18),
              label: Text(primaryAction!.label, textAlign: .center),
              style: FilledButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                elevation: 0,
                shape: shape,
                textStyle: textStyle,
              ),
            ),

          if (primaryAction != null && secondaryAction != null)
            const SizedBox(height: 10),

          // Acción secundaria
          if (secondaryAction != null)
            OutlinedButton.icon(
              onPressed: secondaryAction!.onPressed,
              icon: Icon(secondaryAction!.icon, size: 18),
              label: Text(secondaryAction!.label, textAlign: .center),
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.primary,
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                side: BorderSide(color: colors.outlineVariant),
                shape: shape,
                textStyle: textStyle,
              ),
            ),
        ],
      ),
    );
  }
}

class EmptyAction {
  const EmptyAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
}

// Helper constructors

EmptyAction primary(String label, IconData icon, VoidCallback onPressed) =>
    EmptyAction(label: label, icon: icon, onPressed: onPressed);

EmptyAction secondary(String label, IconData icon, VoidCallback onPressed) =>
    EmptyAction(label: label, icon: icon, onPressed: onPressed);
