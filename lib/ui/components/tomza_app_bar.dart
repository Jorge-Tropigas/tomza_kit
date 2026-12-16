import 'package:material_ui/material_ui.dart';
import 'package:tomza_kit/ui/components/tomza_dialog.dart';
import 'package:tomza_kit/utils/responsive.dart';

/// Tipo de botón que se muestra al inicio del [TomzaAppBar].
enum TomzaAppBarLeadingType { none, back, drawer, menu }

/// Un elemento del menú desplegable elegante que se muestra cuando
/// [TomzaAppBar.leadingType] es [TomzaAppBarLeadingType.menu].
class TomzaAppBarMenuItem {
  const TomzaAppBarMenuItem({
    required this.label,
    required this.onTap,
    this.icon,
    this.assetIcon,
  }) : assert(
         icon != null || assetIcon != null,
         'Debe proporcionar icon o assetIcon',
       );

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final String? assetIcon;
}

class TomzaAppBar extends StatelessWidget implements PreferredSizeWidget {
  const TomzaAppBar({
    required this.title,
    super.key,
    this.backgroundColor,
    this.shadowColor,
    this.titleStyle,
    this.iconColor,
    this.borderRadius = 20.0,
    this.mobileToolbarHeight = kToolbarHeight,
    this.desktopToolbarHeight = 80.0,
    this.mobileFontSize = 18.0,
    this.desktopFontSize = 28.0,
    this.mobileIconSize = 24.0,
    this.desktopIconSize = 28.0,
    this.leadingType = TomzaAppBarLeadingType.none,
    this.showBackButton = false,
    this.leading,
    this.leadingIcon,
    this.leadingAssetIcon,
    this.menuItems,
    this.onDrawerPressed,
    this.onBackPressed,
    this.showNotificationButton = false,
    this.notificationCount = 0,
    this.onNotificationPressed,
    this.onLogoutPressed,
    this.logoutDialogTitle = 'Cerrar Sesión',
    this.logoutDialogDescription = '¿Estás seguro de cerrar sesión?',
    this.extraActions,
    this.flexibleSpaceDecoration,
    this.centerTitle = true,
  });

  final String title;
  final Color? backgroundColor;
  final Color? shadowColor;
  final TextStyle? titleStyle;
  final Color? iconColor;
  final double borderRadius;
  final double mobileToolbarHeight;
  final double desktopToolbarHeight;
  final double mobileFontSize;
  final double desktopFontSize;
  final double mobileIconSize;
  final double desktopIconSize;

  /// Tipo de botón al inicio: ninguno, volver, drawer o menú desplegable.
  final TomzaAppBarLeadingType leadingType;

  /// Si es `true`, muestra automáticamente la flecha de volver sin
  /// necesidad de cambiar [leadingType]. Tiene prioridad sobre [leadingType].
  final bool showBackButton;

  /// Widget personalizado para el leading. Si se provee, ignora [leadingType].
  final Widget? leading;

  /// Icono para [TomzaAppBarLeadingType.menu] o para sobreescribir el de
  /// drawer/back. Se ignora si [leadingAssetIcon] está presente.
  final IconData? leadingIcon;

  /// Asset (imagen) a usar como icono del leading, en vez de un [IconData].
  final String? leadingAssetIcon;

  /// Opciones del menú desplegable cuando [leadingType] es
  /// [TomzaAppBarLeadingType.menu].
  final List<TomzaAppBarMenuItem>? menuItems;

  final VoidCallback? onDrawerPressed;
  final VoidCallback? onBackPressed;

  /// Activa el botón de notificaciones. Cada app decide si lo necesita.
  final bool showNotificationButton;

  /// Cantidad de notificaciones no leídas, para el badge.
  final int notificationCount;
  final VoidCallback? onNotificationPressed;

  /// Lógica a ejecutar cuando el usuario confirma el cierre de sesión.
  /// El botón de salir siempre se muestra; si es null, no hace nada al
  /// confirmar.
  final VoidCallback? onLogoutPressed;
  final String logoutDialogTitle;
  final String logoutDialogDescription;

  /// Acciones adicionales a mostrar después de notificaciones/salir.
  final List<Widget>? extraActions;

  final BoxDecoration? flexibleSpaceDecoration;
  final bool centerTitle;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  Widget _buildLeadingIcon(double iconSize, Color color) {
    if (leadingAssetIcon != null) {
      return Image.asset(
        leadingAssetIcon!,
        width: iconSize,
        height: iconSize,
        color: color,
      );
    }
    return Icon(
      leadingIcon ?? Icons.more_vert_rounded,
      size: iconSize,
      color: color,
    );
  }

  Widget? _buildLeading(
    BuildContext context,
    double iconSize,
    Color icColor,
    bool isMobile,
  ) {
    if (leading != null) return leading;

    if (showBackButton) {
      return IconButton(
        icon: Icon(
          leadingIcon ?? Icons.arrow_back_ios_new_rounded,
          size: iconSize,
          color: icColor,
        ),
        onPressed: onBackPressed ?? () => Navigator.pop(context),
      );
    }

    switch (leadingType) {
      case TomzaAppBarLeadingType.none:
        return null;
      case TomzaAppBarLeadingType.back:
        return IconButton(
          icon: Icon(
            leadingIcon ?? Icons.arrow_back_ios_new_rounded,
            size: iconSize,
            color: icColor,
          ),
          onPressed: onBackPressed ?? () => Navigator.pop(context),
        );
      case TomzaAppBarLeadingType.drawer:
        if (!isMobile) return null;
        return IconButton(
          icon: Icon(
            leadingIcon ?? Icons.menu_rounded,
            size: iconSize,
            color: icColor,
          ),
          onPressed: onDrawerPressed ?? () => Scaffold.of(context).openDrawer(),
        );
      case TomzaAppBarLeadingType.menu:
        final items = menuItems ?? const [];
        if (items.isEmpty) return null;
        return PopupMenuButton<int>(
          icon: _buildLeadingIcon(iconSize, icColor),
          onSelected: (index) => items[index].onTap(),
          itemBuilder: (context) => List.generate(items.length, (index) {
            final item = items[index];
            return PopupMenuItem<int>(
              value: index,
              child: Row(
                children: [
                  item.assetIcon != null
                      ? Image.asset(
                          item.assetIcon!,
                          width: iconSize,
                          height: iconSize,
                        )
                      : Icon(item.icon, size: iconSize),
                  const SizedBox(width: 12),
                  Text(item.label),
                ],
              ),
            );
          }),
        );
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (context) => CustomDialog(
        title: logoutDialogTitle,
        description: logoutDialogDescription,
        type: CustomDialogType.warning,
        onAccept: () {
          Navigator.of(context).pop();
          onLogoutPressed?.call();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isMobile = context.isMobile;
    final double toolbarHeight = isMobile
        ? mobileToolbarHeight
        : desktopToolbarHeight;
    final double fontSize = isMobile ? mobileFontSize : desktopFontSize;
    final double iconSize = isMobile ? mobileIconSize : desktopIconSize;

    final Color bgColor =
        backgroundColor ?? Theme.of(context).colorScheme.primary;
    final Color icColor = iconColor ?? Colors.white;
    final Color shadow = shadowColor ?? bgColor.withValues(alpha: 0.25);

    final BorderRadius radius = BorderRadius.vertical(
      bottom: Radius.circular(borderRadius),
    );

    return AppBar(
      toolbarHeight: toolbarHeight,
      automaticallyImplyLeading: false,
      elevation: 0,
      backgroundColor: Colors.transparent,
      flexibleSpace: Container(
        decoration:
            flexibleSpaceDecoration ??
            BoxDecoration(
              color: bgColor,
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: shadow,
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
      ),
      shape: RoundedRectangleBorder(borderRadius: radius),
      leading: _buildLeading(context, iconSize, icColor, isMobile),
      title: Text(
        title,
        style:
            titleStyle ??
            TextStyle(
              color: icColor,
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
      ),
      centerTitle: centerTitle,
      actions: [
        if (showNotificationButton)
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: Icon(
                  Icons.notifications_rounded,
                  size: iconSize,
                  color: icColor,
                ),
                tooltip: 'Notificaciones',
                onPressed: onNotificationPressed,
              ),
              if (notificationCount > 0)
                Positioned(
                  right: 8,
                  top: 10,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: bgColor, width: 1.5),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      notificationCount > 9 ? '9+' : '$notificationCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        IconButton(
          icon: Icon(Icons.logout_rounded, size: iconSize, color: icColor),
          tooltip: 'Cerrar sesión',
          onPressed: () => _confirmLogout(context),
        ),
        ...?extraActions,
        const SizedBox(width: 8),
      ],
    );
  }
}
