import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

class DrawerItems extends StatelessWidget {
  const DrawerItems({
    required this.title,
    required this.icon,
    required this.route,
    super.key,
    this.context,
    this.currentRoute,
    this.onTap,
  });

  /// No se usa; se conserva para no romper llamadas existentes.
  final BuildContext? context;
  final String title;
  final IconData icon;
  final String route;

  /// Si es null se toma de la ruta activa.
  final String? currentRoute;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool isSelected =
        (currentRoute ?? ModalRoute.of(context)?.settings.name) == route;
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Material(
        borderRadius: BorderRadius.circular(30),
        color: isSelected ? theme.colorScheme.primary : Colors.transparent,
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          selected: isSelected,
          leading: Icon(
            icon,
            color: isSelected
                ? theme.colorScheme.onPrimary
                : theme.iconTheme.color,
          ),
          title: Text(
            title,
            style: GoogleFonts.gabarito(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isSelected
                  ? theme.colorScheme.onPrimary
                  : theme.textTheme.bodyMedium?.color,
            ),
          ),
          onTap:
              onTap ??
              () {
                if (!isSelected) {
                  Navigator.pushReplacementNamed(context, route);
                } else {
                  Navigator.pop(context);
                }
              },
        ),
      ),
    );
  }
}
