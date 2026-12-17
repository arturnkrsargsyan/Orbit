import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/orbit_colors.dart';
import 'package:orbit/presentation/core/theme/orbit_palette.dart';
import 'package:orbit/presentation/core/theme/orbit_palettes.dart';
import 'package:orbit/presentation/core/theme/orbit_radii.dart';
import 'package:orbit/presentation/core/theme/orbit_spacing.dart';
import 'package:orbit/presentation/core/theme/orbit_typography.dart';

/// Builds the app's light and dark [ThemeData] from a palette.
abstract final class OrbitTheme {
  static ThemeData light([OrbitPalette palette = OrbitPalettes.terracotta]) =>
      build(palette, Brightness.light);

  static ThemeData dark([OrbitPalette palette = OrbitPalettes.terracotta]) =>
      build(palette, Brightness.dark);

  static ThemeData build(OrbitPalette palette, Brightness brightness) {
    final c = palette.scheme(brightness);
    final isLight = brightness == Brightness.light;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: c.onAccent,
      primaryContainer: c.accentSoft,
      onPrimaryContainer: c.textPrimary,
      secondary: c.accent,
      onSecondary: c.onAccent,
      secondaryContainer: c.accentSoft,
      onSecondaryContainer: c.textPrimary,
      tertiary: c.accent,
      onTertiary: c.onAccent,
      error: c.error,
      onError: isLight ? Colors.white : const Color(0xFF601410),
      surface: c.surface,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      surfaceDim: c.background,
      surfaceBright: c.surface,
      surfaceContainerLowest: c.surface,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surfaceMuted,
      surfaceContainerHighest: c.surfaceMuted,
      outline: c.border,
      outlineVariant: c.border,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: c.textPrimary,
      onInverseSurface: c.background,
      inversePrimary: c.accentSoft,
      surfaceTint: Colors.transparent,
    );

    final textTheme = OrbitTypography.textTheme.apply(
      fontFamily: OrbitTypography.fontFamily,
      bodyColor: c.textPrimary,
      displayColor: c.textPrimary,
    );

    const buttonShape = RoundedRectangleBorder(borderRadius: OrbitRadii.mdAll);
    const buttonSize = Size(64, 48);
    const buttonPadding = EdgeInsets.symmetric(horizontal: OrbitSpacing.xl);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: OrbitTypography.fontFamily,
      textTheme: textTheme,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      extensions: [OrbitColors.from(palette, brightness)],
      appBarTheme: AppBarThemeData(
        backgroundColor: c.background,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        // Hover and tap highlights stay inside the rounded corners.
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: OrbitRadii.lgAll,
          side: BorderSide(color: c.border),
        ),
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: OrbitSpacing.screen,
        ),
        iconColor: c.textSecondary,
        titleTextStyle: textTheme.bodyLarge,
        subtitleTextStyle: textTheme.bodyMedium?.copyWith(
          color: c.textSecondary,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: buttonShape,
          foregroundColor: c.textPrimary,
          side: BorderSide(color: c.border),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: buttonShape,
          foregroundColor: c.accent,
          textStyle: textTheme.labelLarge,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: c.surface,
          foregroundColor: c.textSecondary,
          selectedBackgroundColor: c.accentSoft,
          selectedForegroundColor: c.textPrimary,
          side: BorderSide(color: c.border),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: c.surfaceMuted,
        hintStyle: textTheme.bodyLarge?.copyWith(color: c.textSecondary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: OrbitSpacing.lg,
          vertical: OrbitSpacing.md,
        ),
        border: const OutlineInputBorder(
          borderRadius: OrbitRadii.mdAll,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: OrbitRadii.mdAll,
          borderSide: BorderSide(color: c.accent, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: c.accentSoft,
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        // The selected icon takes the accent, so the clay shows in the
        // chrome and not only as its dark tint.
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? c.accent
                : c.textSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected)
                ? c.textPrimary
                : c.textSecondary,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: c.surface,
        elevation: 0,
        indicatorColor: c.accentSoft,
        indicatorShape: const StadiumBorder(),
        labelType: NavigationRailLabelType.all,
        selectedIconTheme: IconThemeData(color: c.accent),
        unselectedIconTheme: IconThemeData(color: c.textSecondary),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: c.textPrimary,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: c.textSecondary,
        ),
      ),
      iconTheme: IconThemeData(color: c.textSecondary, size: 24),
      // Filled with the accent: the one bold action on a screen. Material's
      // default (the pale container) turned into brown on brown in dark.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        extendedTextStyle: textTheme.labelLarge,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        modalBackgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: c.border,
        dragHandleSize: const Size(36, 4),
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(OrbitRadii.xl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: OrbitRadii.xlAll),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: c.textSecondary,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.accentSoft,
        disabledColor: c.surfaceMuted,
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected) ? c.accent : c.border,
          ),
        ),
        shape: const StadiumBorder(),
        labelStyle: textTheme.labelLarge?.copyWith(color: c.textPrimary),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(
          horizontal: OrbitSpacing.xs,
          vertical: OrbitSpacing.xs,
        ),
        elevation: 0,
        pressElevation: 0,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: OrbitRadii.xlAll),
        headerBackgroundColor: c.surface,
        headerForegroundColor: c.textPrimary,
        dividerColor: c.border,
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: c.surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: OrbitRadii.xlAll),
        hourMinuteShape: const RoundedRectangleBorder(
          borderRadius: OrbitRadii.mdAll,
        ),
        dayPeriodShape: const RoundedRectangleBorder(
          borderRadius: OrbitRadii.mdAll,
        ),
        dialBackgroundColor: c.surfaceMuted,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.textPrimary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: c.background),
        shape: const RoundedRectangleBorder(borderRadius: OrbitRadii.mdAll),
      ),
    );
  }
}
