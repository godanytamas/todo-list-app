import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_font_sizes.dart';

/// Lágy, kártyás Material 3 téma világos és sötét módhoz: Poppins betűk,
/// nagy, vastag címek, erősen lekerekített kártyák és vezérlők, világos
/// szürke háttéren fehér felületek. Minden szín az [AppColors]-ból jön.
abstract final class AppTheme {
  /// A gombok (és a mellettük álló mezők) magassága.
  static const double buttonHeight = 36;

  /// Számok, dátumok, típuskódok (referencia: API-kliens felület).
  static const monoFamily = 'JetBrainsMono';

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  /// Betűcsalád (assets/fonts, SIL OFL).
  static const fontFamily = 'Poppins';

  /// Kártyák, lapok sarka.
  static const cardRadius = 6.0;

  /// Gombok, mezők sarka.
  static const controlRadius = 6.0;

  /// Szöveg- és ikonszín egy chipen: kiválasztva a teli primary háttérhez
  /// illő világos szín (a chip téma a címke színét nem állapot szerint
  /// adja, ezért a kiválasztható chipek ezt használják).
  /// A feladat adatlapjának fő mezői (cím, részfeladat, ismétlődés, hely):
  /// 16 px, w500.
  static TextStyle? taskFieldStyle(BuildContext context) => Theme.of(context)
      .textTheme
      .bodyLarge
      ?.copyWith(fontSize: AppFontSizes.taskField, fontWeight: FontWeight.w500);

  /// Kártya (pl. feladat) hover színe: ugyanaz, mint a kitöltött mező
  /// hover állapota, így a kártya nem olvad bele a háttérbe.
  static Color cardHover(BuildContext context) {
    final theme = Theme.of(context);
    final fill =
        theme.inputDecorationTheme.fillColor ??
        theme.colorScheme.surfaceContainer;
    return Color.alphaBlend(theme.hoverColor, fill);
  }

  static Color chipForeground(BuildContext context, bool selected) {
    final scheme = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    if (!selected) return scheme.onSurfaceVariant;
    return light ? AppColors.brand : AppColors.skyLight;
  }

  static ThemeData _build(Brightness brightness) {
    final light = brightness == Brightness.light;
    final seeded = ColorScheme.fromSeed(
      seedColor: AppColors.brand,
      brightness: brightness,
    );
    // Világos módban a primary pontosan a brand szín; a kiegészítő színek
    // (narancs, égkék) adják a secondary/tertiary szerepet.
    final scheme = light
        ? seeded.copyWith(
            primary: AppColors.brand,
            onPrimary: Colors.white,
            secondary: AppColors.accent,
            onSecondary: Colors.white,
            secondaryContainer: const Color(0xFFFFE6CC),
            onSecondaryContainer: const Color(0xFF5A2E00),
            tertiary: AppColors.sky,
            onTertiary: Colors.white,
            surface: AppColors.backgroundLight,
            surfaceContainerLowest: Colors.white,
            surfaceContainerLow: Colors.white,
            surfaceContainer: const Color(0xFFF0F2F5),
            surfaceContainerHigh: const Color(0xFFEBEEF2),
            surfaceContainerHighest: const Color(0xFFE4E8ED),
            onSurfaceVariant: const Color(0xFF8A94A6),
            outlineVariant: const Color(0xFFE4E8ED),
          )
        : seeded.copyWith(
            secondary: AppColors.accent,
            onSecondary: Colors.white,
            tertiary: AppColors.sky,
            surface: AppColors.backgroundDark,
            surfaceContainerLowest: AppColors.backgroundDark,
            surfaceContainerLow: AppColors.cardDarkFlat,
            surfaceContainer: AppColors.surfaceDarkContainer,
            surfaceContainerHigh: AppColors.surfaceDarkHigh,
            surfaceContainerHighest: AppColors.surfaceDarkHighest,
            onSurface: AppColors.textDark,
            onSurfaceVariant: AppColors.textMutedDark,
            outline: AppColors.outlineDark,
            outlineVariant: AppColors.outlineVariantDark,
          );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
    );
    final t = base.textTheme;
    final strong = scheme.onSurface;
    final textTheme = t.copyWith(
      displaySmall: t.displaySmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: strong,
      ),
      headlineLarge: t.headlineLarge?.copyWith(
        fontWeight: FontWeight.w700,
        color: strong,
      ),
      headlineMedium: t.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: strong,
      ),
      headlineSmall: t.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: strong,
      ),
      titleLarge: t.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: t.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      bodyLarge: t.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
    );

    final control = BorderRadius.circular(controlRadius);
    const buttonSize = Size(64, buttonHeight);
    const buttonText = TextStyle(
      fontFamily: fontFamily,
      fontSize: AppFontSizes.button,
      fontWeight: FontWeight.w600,
    );
    final cardColor = light ? Colors.white : AppColors.cardDarkFlat;
    final fieldFill = light ? Colors.white : AppColors.backgroundDark;
    final line = light ? AppColors.borderLight : AppColors.borderDark;
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(cardRadius),
      side: BorderSide(color: line),
    );
    const onAccent = AppColors.onAccent;

    return base.copyWith(
      textTheme: textTheme,
      scaffoldBackgroundColor: scheme.surface,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall?.copyWith(
          fontSize: AppFontSizes.pageTitle,
          fontWeight: FontWeight.w500,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: cardShape,
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        // A label a mezőben marad (helyőrzőként), nem úszik fel.
        floatingLabelBehavior: FloatingLabelBehavior.never,
        filled: true,
        fillColor: fieldFill,
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: control,
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: control,
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: control,
          borderSide: const BorderSide(color: AppColors.accent, width: 1.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: control,
          borderSide: BorderSide(color: scheme.error, width: 1.2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: light ? AppColors.brand : AppColors.skyLight,
          foregroundColor: light ? Colors.white : AppColors.onSkyButton,
          minimumSize: buttonSize,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          textStyle: buttonText,
          shape: RoundedRectangleBorder(borderRadius: control),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: buttonSize,
          elevation: 0,
          textStyle: buttonText,
          shape: RoundedRectangleBorder(borderRadius: control),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          foregroundColor: scheme.onSurface,
          textStyle: buttonText,
          side: BorderSide(
            color: light
                ? AppColors.outlinedButtonBorderLight
                : AppColors.outlinedButtonBorderDark,
          ),
          shape: RoundedRectangleBorder(borderRadius: control),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: light ? AppColors.brand : AppColors.skyLight,
          minimumSize: const Size(48, 32),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          textStyle: buttonText.copyWith(fontSize: AppFontSizes.textButton),
          shape: RoundedRectangleBorder(borderRadius: control),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: control),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.accent,
        foregroundColor: onAccent,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        sizeConstraints: const BoxConstraints.tightFor(width: 48, height: 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        side: BorderSide(color: scheme.outline, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.success : null,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.accent : null,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.transparent : null,
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.accent : null,
        ),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.accent,
        thumbColor: AppColors.accent,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.accent,
      ),
      // Kiválasztott chip: teli brand háttér; a rajta lévő szöveg és ikonok
      // színét a [chipForeground] adja.
      chipTheme: ChipThemeData(
        // Sötét témában telt háttér, hogy a lapokon (kártyaszínű háttéren)
        // is elüssön.
        backgroundColor: Colors.transparent,
        selectedColor: light
            ? AppColors.chipSelectedLight
            : AppColors.chipSelectedDark,
        secondarySelectedColor: light
            ? AppColors.chipSelectedLight
            : AppColors.chipSelectedDark,
        checkmarkColor: light ? AppColors.brand : AppColors.skyLight,
        showCheckmark: false,
        side: BorderSide.none,
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w500,
          color: scheme.onSurface,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w500,
          color: light ? AppColors.brand : AppColors.skyLight,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: light
              ? AppColors.chipSelectedLight
              : AppColors.chipSelectedDark,
          selectedForegroundColor: light ? AppColors.brand : AppColors.skyLight,
          side: BorderSide(color: line),
          shape: RoundedRectangleBorder(borderRadius: control),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: line),
        ),
        titleTextStyle: textTheme.titleLarge?.copyWith(color: scheme.onSurface),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: scheme.outlineVariant,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: control,
          side: BorderSide(color: line),
        ),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(cardColor),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: control),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: light ? AppColors.brand : AppColors.cardDark,
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: Colors.white,
        ),
        actionTextColor: AppColors.sun,
        shape: RoundedRectangleBorder(borderRadius: control),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: light ? AppColors.brand : AppColors.cardDark,
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: const TextStyle(
          fontFamily: fontFamily,
          color: Colors.white,
          fontSize: AppFontSizes.tooltip,
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(right: Radius.circular(32)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.6),
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: control),
        titleTextStyle: textTheme.bodyLarge?.copyWith(color: scheme.onSurface),
      ),
    );
  }
}
