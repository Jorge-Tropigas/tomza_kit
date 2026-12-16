import 'package:material_ui/material_ui.dart';
import 'package:tomza_kit/utils/responsive.dart';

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
    this.showDrawerButton = false,
    this.showBackButton = false,
    this.leading,
    this.onDrawerPressed,
    this.onBackPressed,
    this.actions,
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
  final bool showDrawerButton;
  final bool showBackButton;
  final Widget? leading;
  final VoidCallback? onDrawerPressed;
  final VoidCallback? onBackPressed;
  final List<Widget>? actions;
  final BoxDecoration? flexibleSpaceDecoration;
  final bool centerTitle;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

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

    Widget? resolvedLeading = leading;
    if (resolvedLeading == null) {
      if (showDrawerButton && isMobile) {
        resolvedLeading = IconButton(
          icon: Icon(Icons.menu_rounded, size: iconSize, color: icColor),
          onPressed: onDrawerPressed ?? () => Scaffold.of(context).openDrawer(),
        );
      } else if (showBackButton) {
        resolvedLeading = IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: iconSize,
            color: icColor,
          ),
          onPressed: onBackPressed ?? () => Navigator.pop(context),
        );
      }
    }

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
      leading: resolvedLeading,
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
      actions: actions,
    );
  }
}
