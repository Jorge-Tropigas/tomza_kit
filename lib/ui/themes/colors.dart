import 'package:material_ui/material_ui.dart';

/// Paleta Premium Muted para la marca Unigas.
class UnigasColors {
  UnigasColors._();

  // Paleta Premium Muted
  static const Color primary = Color(0xFF253058);
  static const Color secondary = Color(0xFFC83A32);
  static const Color accent = Color(0xFFD8C53A);
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);

  static const Color textPrimary = Color(0xFF242423);
  static const Color textSecondary = Color(0xFF6B6B66);
  static const Color dividerSoft = Color(0xFFE2DED2);

  // Variantes para gradientes o estados
  static const Color primaryDark = Color(0xFF1A2143);
  static const Color secondaryDark = Color(0xFFA02A25);
  static const Color white = Colors.white;

  // Fondo neutro tibio para pantallas (deriva de dividerSoft) que da
  // contraste premium a las tarjetas blancas sin salir de la paleta.
  static const Color scaffoldBackground = Color(0xFFF7F5F1);

  /// Gradientes útiles
  static const Gradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[primary, primaryDark],
  );

  static const Gradient secondaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[secondary, secondaryDark],
  );

  static const Gradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[white, scaffoldBackground],
  );
}

/// Paleta Material Design 3 para la marca GranelGT.
class GranelGTColors {
  GranelGTColors._();

  // Paleta principal
  static const Color primary = Color(0xFFC83A32);
  static const Color primaryDark = Color(0xFFA02A25);
  static const Color accent = Color(0xFFD8C53A);
  static const Color secondary = Color(0xFF243F73);
  static const Color secondaryDark = Color(0xFF1A2E52);
  static const Color tertiary = Color(0xFF6C5D2F);
  static const Color tertiaryDark = Color(0xFFD8C58D);
  static const Color background = Color(0xFFFFFBFF);
  static const Color surface = Color(0xFFFFFBFF);
  static const Color white = Colors.white;

  // Texto
  static const Color textPrimary = Color(0xFF242423);
  static const Color textSecondary = Color(0xFF6B6B66);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color onBackground = Color(0xFF201A18);
  static const Color onSurface = Color(0xFF201A18);

  // Contenedores
  static const Color primaryContainer = Color(0xFFFFDBD1);
  static const Color onPrimaryContainer = Color(0xFF3B0900);
  static const Color secondaryContainer = Color(0xFFFFDBD1);
  static const Color onSecondaryContainer = Color(0xFF2C150F);
  static const Color tertiaryContainer = Color(0xFFF5E1A7);
  static const Color onTertiaryContainer = Color(0xFF231B00);

  // Error
  static const Color error = Color(0xFFBA1B1B);
  static const Color errorDark = Color(0xFFFFB4AB);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color onErrorContainer = Color(0xFF410002);

  // Superficie y bordes
  static const Color surfaceVariant = Color(0xFFF5DED8);
  static const Color onSurfaceVariant = Color(0xFF53433F);
  static const Color outline = Color(0xFF85736E);
  static const Color dividerSoft = Color(0xFFF5F5F5);
  static const Color surfaceTint = Color(0xFFC83A32);
  static const Color shadow = Color(0xFF000000);

  // Inversas
  static const Color inverseSurface = Color(0xFF362F2D);
  static const Color inverseOnSurface = Color(0xFFFBEEEB);
  static const Color inversePrimary = Color(0xFFFFB5A0);

  // Semi-transparentes
  static const Color blackSemiTransparent = Color(0xB2000000);
  static const Color blackSemiTransparent2 = Color(0x66000000);

  // Iconos y UI
  static const Color iconBackground = Color(0xFFDBDBDB);
  static const Color iconGrey = Color(0xFFBBBBBB);
  static const Color green = Color(0xFF4CAF50);
  static const Color grey = Color(0xFF9E9E9E);

  // Componentes específicos
  static const Color scaffoldBackground = Color(0xFFF7F5F1);

  // Material Theme Dark
  static const Color darkPrimary = Color(0xFFFFB5A0);
  static const Color darkOnPrimary = Color(0xFF5F1500);
  static const Color darkPrimaryContainer = Color(0xFF862200);
  static const Color darkOnPrimaryContainer = Color(0xFFFFDBD1);
  static const Color darkSecondary = Color(0xFFE7BDB2);
  static const Color darkOnSecondary = Color(0xFF442A22);
  static const Color darkSecondaryContainer = Color(0xFF5D4037);
  static const Color darkOnSecondaryContainer = Color(0xFFFFDBD1);
  static const Color darkTertiary = Color(0xFFD8C58D);
  static const Color darkOnTertiary = Color(0xFF3B2F05);
  static const Color darkTertiaryContainer = Color(0xFF534619);
  static const Color darkOnTertiaryContainer = Color(0xFFF5E1A7);
  static const Color darkError = Color(0xFFFFB4AB);
  static const Color darkErrorContainer = Color(0xFF93000A);
  static const Color darkOnError = Color(0xFF690005);
  static const Color darkOnErrorContainer = Color(0xFFFFDAD6);
  static const Color darkBackground = Color(0xFF201A18);
  static const Color darkOnBackground = Color(0xFFEDE0DC);
  static const Color darkSurface = Color(0xFF201A18);
  static const Color darkOnSurface = Color(0xFFEDE0DC);
  static const Color darkSurfaceVariant = Color(0xFF53433F);
  static const Color darkOnSurfaceVariant = Color(0xFFD8C2BC);
  static const Color darkOutline = Color(0xFFA08C87);
  static const Color darkInverseOnSurface = Color(0xFF201A18);
  static const Color darkInverseSurface = Color(0xFFEDE0DC);
  static const Color darkInversePrimary = Color(0xFFC83A32);
  static const Color darkShadow = Color(0xFF000000);
  static const Color darkSurfaceTint = Color(0xFFFFB5A0);

  /// Gradientes útiles
  static const Gradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[primary, primaryDark],
  );

  static const Gradient secondaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[secondary, secondaryDark],
  );

  static const Gradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[white, scaffoldBackground],
  );
}

/// Paleta Material Design 3 para la marca TropigasGT.
class TropigasGTColors {
  TropigasGTColors._();

  // Paleta principal
  static const Color primary = Color(0xFFDF7401);
  static const Color primaryDark = Color(0xFF11094B);
  static const Color accent = Color(0xFFFFC107);
  static const Color secondary = Color(0xFF77574E);
  static const Color secondaryDark = Color(0xFFE7BDB2);
  static const Color tertiary = Color(0xFF6C5D2F);
  static const Color tertiaryDark = Color(0xFFD8C58D);
  static const Color background = Color(0xFFFFFBFF);
  static const Color surface = Color(0xFFFFFBFF);
  static const Color white = Colors.white;

  // Texto
  static const Color textPrimary = Color(0xFF242423);
  static const Color textSecondary = Color(0xFF6B6B66);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color onBackground = Color(0xFF201A18);
  static const Color onSurface = Color(0xFF201A18);

  // Contenedores
  static const Color primaryContainer = Color(0xFFFFDBD1);
  static const Color onPrimaryContainer = Color(0xFF3B0900);
  static const Color secondaryContainer = Color(0xFFFFDBD1);
  static const Color onSecondaryContainer = Color(0xFF2C150F);
  static const Color tertiaryContainer = Color(0xFFF5E1A7);
  static const Color onTertiaryContainer = Color(0xFF231B00);

  // Error
  static const Color error = Color(0xFFBA1B1B);
  static const Color errorDark = Color(0xFFFFB4AB);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color onErrorContainer = Color(0xFF410002);

  // Superficie y bordes
  static const Color surfaceVariant = Color(0xFFF5DED8);
  static const Color onSurfaceVariant = Color(0xFF53433F);
  static const Color outline = Color(0xFF85736E);
  static const Color dividerSoft = Color(0xFFF5F5F5);
  static const Color surfaceTint = Color(0xFFDF7401);
  static const Color shadow = Color(0xFF000000);

  // Inversas
  static const Color inverseSurface = Color(0xFF362F2D);
  static const Color inverseOnSurface = Color(0xFFFBEEEB);
  static const Color inversePrimary = Color(0xFFFFB5A0);

  // Semi-transparentes
  static const Color blackSemiTransparent = Color(0xB2000000);
  static const Color blackSemiTransparent2 = Color(0x66000000);

  // Iconos y UI
  static const Color iconBackground = Color(0xFFDBDBDB);
  static const Color iconGrey = Color(0xFFBBBBBB);
  static const Color green = Color(0xFF4CAF50);
  static const Color grey = Color(0xFF9E9E9E);

  // Componentes específicos
  static const Color editField = Color(0xFFEEE8AA);
  static const Color nonEditField = Color(0xFFFFFFFF);
  static const Color winBackground = Color(0xFFA4A4A4);
  static const Color button = Color(0xFF51C2FB);
  static const Color layoutBorder = Color(0xFF476B6B);
  static const Color focusedEditTxt = Color(0xFFDF7401);
  static const Color toolBar = Color(0xFFDF7401);
  static const Color circleBackground = Color(0xFFFF8000);
  static const Color circleBackgroundDis = Color(0xFF9C9C9C);
  static const Color circleBackgroundTitle = Color(0xFF000000);
  static const Color swipeListItem = Color(0xFFC4D4D4);
  static const Color squareFactura = Color(0xFFFFFFFF);
  static const Color scaffoldBackground = Color(0xFFF7F5F1);

  // Material Theme Dark
  static const Color darkPrimary = Color(0xFFFFB5A0);
  static const Color darkOnPrimary = Color(0xFF5F1500);
  static const Color darkPrimaryContainer = Color(0xFF862200);
  static const Color darkOnPrimaryContainer = Color(0xFFFFDBD1);
  static const Color darkSecondary = Color(0xFFE7BDB2);
  static const Color darkOnSecondary = Color(0xFF442A22);
  static const Color darkSecondaryContainer = Color(0xFF5D4037);
  static const Color darkOnSecondaryContainer = Color(0xFFFFDBD1);
  static const Color darkTertiary = Color(0xFFD8C58D);
  static const Color darkOnTertiary = Color(0xFF3B2F05);
  static const Color darkTertiaryContainer = Color(0xFF534619);
  static const Color darkOnTertiaryContainer = Color(0xFFF5E1A7);
  static const Color darkError = Color(0xFFFFB4AB);
  static const Color darkErrorContainer = Color(0xFF93000A);
  static const Color darkOnError = Color(0xFF690005);
  static const Color darkOnErrorContainer = Color(0xFFFFDAD6);
  static const Color darkBackground = Color(0xFF201A18);
  static const Color darkOnBackground = Color(0xFFEDE0DC);
  static const Color darkSurface = Color(0xFF201A18);
  static const Color darkOnSurface = Color(0xFFEDE0DC);
  static const Color darkSurfaceVariant = Color(0xFF53433F);
  static const Color darkOnSurfaceVariant = Color(0xFFD8C2BC);
  static const Color darkOutline = Color(0xFFA08C87);
  static const Color darkInverseOnSurface = Color(0xFF201A18);
  static const Color darkInverseSurface = Color(0xFFEDE0DC);
  static const Color darkInversePrimary = Color(0xFFDF7401);
  static const Color darkShadow = Color(0xFF000000);
  static const Color darkSurfaceTint = Color(0xFFFFB5A0);

  /// Gradientes útiles
  static const Gradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[primary, primaryDark],
  );

  static const Gradient secondaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[secondary, secondaryDark],
  );

  static const Gradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[white, scaffoldBackground],
  );
}

/// Paleta Material Design 3 para la marca TomzaGas.
class TomzaGasColors {
  TomzaGasColors._();

  // Paleta principal
  static const Color primary = Color(0xFFB02F00);
  static const Color primaryDark = Color(0xFFFFB5A0);
  static const Color accent = Color(0xFFFFC107);
  static const Color secondary = Color(0xFF77574E);
  static const Color secondaryDark = Color(0xFFE7BDB2);
  static const Color tertiary = Color(0xFF6C5D2F);
  static const Color tertiaryDark = Color(0xFFD8C58D);
  static const Color background = Color(0xFFFFFBFF);
  static const Color surface = Color(0xFFFFFBFF);
  static const Color white = Colors.white;

  // Texto
  static const Color textPrimary = Color(0xFF242423);
  static const Color textSecondary = Color(0xFF6B6B66);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color onBackground = Color(0xFF201A18);
  static const Color onSurface = Color(0xFF201A18);

  // Contenedores
  static const Color primaryContainer = Color(0xFFFFDBD1);
  static const Color onPrimaryContainer = Color(0xFF3B0900);
  static const Color secondaryContainer = Color(0xFFFFDBD1);
  static const Color onSecondaryContainer = Color(0xFF2C150F);
  static const Color tertiaryContainer = Color(0xFFF5E1A7);
  static const Color onTertiaryContainer = Color(0xFF231B00);

  // Error
  static const Color error = Color(0xFFBA1B1B);
  static const Color errorDark = Color(0xFFFFB4AB);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color onErrorContainer = Color(0xFF410002);

  // Superficie y bordes
  static const Color surfaceVariant = Color(0xFFF5DED8);
  static const Color onSurfaceVariant = Color(0xFF53433F);
  static const Color outline = Color(0xFF85736E);
  static const Color dividerSoft = Color(0xFFF5F5F5);
  static const Color surfaceTint = Color(0xFFB02F00);
  static const Color shadow = Color(0xFF000000);

  // Inversas
  static const Color inverseSurface = Color(0xFF362F2D);
  static const Color inverseOnSurface = Color(0xFFFBEEEB);
  static const Color inversePrimary = Color(0xFFFFB5A0);

  // Semi-transparentes
  static const Color blackSemiTransparent = Color(0xB2000000);
  static const Color blackSemiTransparent2 = Color(0x66000000);

  // Iconos y UI
  static const Color iconBackground = Color(0xFFDBDBDB);
  static const Color iconGrey = Color(0xFFBBBBBB);
  static const Color green = Color(0xFF4CAF50);
  static const Color grey = Color(0xFF9E9E9E);

  // Componentes específicos
  static const Color editField = Color(0xFFEEE8AA);
  static const Color nonEditField = Color(0xFFFFFFFF);
  static const Color winBackground = Color(0xFFA4A4A4);
  static const Color button = Color(0xFF51C2FB);
  static const Color layoutBorder = Color(0xFF476B6B);
  static const Color focusedEditTxt = Color(0xFFDF7401);
  static const Color toolBar = Color(0xFFDF7401);
  static const Color circleBackground = Color(0xFFFF8000);
  static const Color circleBackgroundDis = Color(0xFF9C9C9C);
  static const Color circleBackgroundTitle = Color(0xFF000000);
  static const Color swipeListItem = Color(0xFFC4D4D4);
  static const Color squareFactura = Color(0xFFFFFFFF);
  static const Color scaffoldBackground = Color(0xFFFFFBFF);

  // Material Theme Dark
  static const Color darkPrimary = Color(0xFFFFB5A0);
  static const Color darkOnPrimary = Color(0xFF5F1500);
  static const Color darkPrimaryContainer = Color(0xFF862200);
  static const Color darkOnPrimaryContainer = Color(0xFFFFDBD1);
  static const Color darkSecondary = Color(0xFFE7BDB2);
  static const Color darkOnSecondary = Color(0xFF442A22);
  static const Color darkSecondaryContainer = Color(0xFF5D4037);
  static const Color darkOnSecondaryContainer = Color(0xFFFFDBD1);
  static const Color darkTertiary = Color(0xFFD8C58D);
  static const Color darkOnTertiary = Color(0xFF3B2F05);
  static const Color darkTertiaryContainer = Color(0xFF534619);
  static const Color darkOnTertiaryContainer = Color(0xFFF5E1A7);
  static const Color darkError = Color(0xFFFFB4AB);
  static const Color darkErrorContainer = Color(0xFF93000A);
  static const Color darkOnError = Color(0xFF690005);
  static const Color darkOnErrorContainer = Color(0xFFFFDAD6);
  static const Color darkBackground = Color(0xFF201A18);
  static const Color darkOnBackground = Color(0xFFEDE0DC);
  static const Color darkSurface = Color(0xFF201A18);
  static const Color darkOnSurface = Color(0xFFEDE0DC);
  static const Color darkSurfaceVariant = Color(0xFF53433F);
  static const Color darkOnSurfaceVariant = Color(0xFFD8C2BC);
  static const Color darkOutline = Color(0xFFA08C87);
  static const Color darkInverseOnSurface = Color(0xFF201A18);
  static const Color darkInverseSurface = Color(0xFFEDE0DC);
  static const Color darkInversePrimary = Color(0xFFB02F00);
  static const Color darkShadow = Color(0xFF000000);
  static const Color darkSurfaceTint = Color(0xFFFFB5A0);

  /// Gradientes útiles
  static const Gradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[primary, primaryDark],
  );

  static const Gradient secondaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[secondary, secondaryDark],
  );

  static const Gradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[white, scaffoldBackground],
  );
}
