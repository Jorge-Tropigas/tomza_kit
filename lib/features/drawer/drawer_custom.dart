import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tomza_kit/features/drawer/drawer_items.dart';
import 'package:tomza_kit/ui/components/image/tomza_image.dart';
import 'package:tomza_kit/utils/responsive.dart';

/// Grupo de opciones con un encabezado opcional.
class DrawerSection {
  const DrawerSection({required this.items, this.title});

  final String? title;
  final List<DrawerItems> items;
}

/// Drawer general: imagen de cabecera, secciones de opciones y un pie con la
/// versión y el logo de la app.
class DrawerCustom extends StatelessWidget {
  const DrawerCustom({
    required this.sections,
    super.key,
    this.headerImage,
    this.version,
    this.logoAsset,
    this.logoWidth = 245,
    this.logoHeight = 65,
  });

  final List<DrawerSection> sections;

  /// Imagen de fondo de la cabecera. Si es null no se muestra cabecera.
  final ImageProvider? headerImage;

  /// Versión de la app. Si es null no se muestra el chip.
  final Future<String>? version;

  /// Ruta del asset del logo en el pie. Si es null no se muestra.
  final String? logoAsset;
  final double logoWidth;
  final double logoHeight;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color backgroundColor =
        theme.drawerTheme.backgroundColor ??
        (theme.brightness == Brightness.dark
            ? const Color(0xFF1E1E1E)
            : const Color(0xFFF8F9FA));

    return SafeArea(
      child: Drawer(
        backgroundColor: backgroundColor,
        child: Column(
          children: <Widget>[
            if (headerImage != null) ...<Widget>[
              Container(
                height: context.isSmallMobile ? 120 : 160,
                width: double.infinity,
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: headerImage!,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const Divider(height: 1),
            ],
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _buildSections(theme),
                ),
              ),
            ),
            if (version != null || logoAsset != null) ...<Widget>[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 27),
                child: Column(
                  children: <Widget>[
                    if (version != null) _buildVersion(theme),
                    if (logoAsset != null)
                      TomzaImage.asset(
                        logoAsset,
                        width: logoWidth,
                        height: logoHeight,
                        fit: BoxFit.contain,
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSections(ThemeData theme) {
    final TextStyle? headerStyle = theme.textTheme.labelLarge?.copyWith(
      color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
      letterSpacing: 0.6,
      fontWeight: FontWeight.w700,
      fontSize: 12,
    );

    return <Widget>[
      for (final DrawerSection section in sections) ...<Widget>[
        if (section.title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(section.title!.toUpperCase(), style: headerStyle),
          ),
        ...section.items,
      ],
    ];
  }

  Widget _buildVersion(ThemeData theme) {
    return FutureBuilder<String>(
      future: version,
      builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
        return Chip(
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
          side: BorderSide(
            color: theme.colorScheme.secondary.withValues(alpha: 0.2),
          ),
          avatar: const Icon(Icons.info, size: 18),
          label: Text(
            'Versión ${snapshot.data ?? ''}',
            style: GoogleFonts.gabarito(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      },
    );
  }
}
