import 'package:material_ui/material_ui.dart';

// The palette (user choice): one blue accent for both themes, on plain grey surfaces, as a blue screen would hide it. Every other color drawn on a surface is a darker shade in light and a lighter shade in dark (user rule).
class AppColors extends ThemeExtension<AppColors> {
  const AppColors._({
    required this.background,
    required this.surface,
    required this.subtle,
    required this.border,
    required this.text,
    required this.muted,
    required this.faint,
    required this.error,
  });

  static const light = AppColors._(
    background: Color(0xFFF3F4F6),
    surface: Color(0xFFFFFFFF),
    subtle: Color(0xFFE4E6EA),
    border: Color(0xFF82868F),
    text: Color(0xFF17181C),
    muted: Color(0xFF52555D),
    faint: Color(0xFF5E626B),
    error: Color(0xFFC8141E),
  );

  static const dark = AppColors._(
    background: Color(0xFF18191C),
    surface: Color(0xFF242529),
    subtle: Color(0xFF37393F),
    border: Color(0xFF858993),
    text: Color(0xFFF5F6F8),
    muted: Color(0xFFC2C5CC),
    faint: Color(0xFFABAEB7),
    error: Color(0xFFFF8F8A),
  );

  static AppColors of(Brightness brightness) =>
      brightness == Brightness.light ? light : dark;

  // The screen.
  final Color background;
  // What lies on the screen: cards, sheets, dialogs.
  final Color surface;
  // Dividers and quiet fills: a small step away from what is under it.
  final Color subtle;
  // Outlines of what can be tapped, at 3:1.
  final Color border;
  final Color text;
  final Color muted;
  // Fainter than [muted], for what cannot be tapped. Still 4.5:1 or more on every surface and on [subtle] (user choice).
  final Color faint;
  // What failed, and what deletes.
  final Color error;

  // The accent, the same in both themes (user choice): what is selected, progress bars and what to tap next. Only for fills, bars and outlines, never for text or thin icons, as no single shade is easy to read in both themes.
  Color get highlight => const Color(0xFF1F6FEB);
  Color get onHighlight => const Color(0xFFFFFFFF);
  // The fill of the button that quits or removes, the same in both themes so that its white mark always reads.
  Color get errorFill => light.error;

  // Flutter asks for it, but the app never changes a single color.
  // coverage:ignore-start
  @override
  AppColors copyWith() => this;
  // coverage:ignore-end

  // Blends every color while the theme switches between light and dark.
  @override
  AppColors lerp(AppColors? other, double t) {
    final end = other ?? this;
    Color mix(Color Function(AppColors colors) pick) =>
        Color.lerp(pick(this), pick(end), t) ?? pick(end);
    return AppColors._(
      background: mix((colors) => colors.background),
      surface: mix((colors) => colors.surface),
      subtle: mix((colors) => colors.subtle),
      border: mix((colors) => colors.border),
      text: mix((colors) => colors.text),
      muted: mix((colors) => colors.muted),
      faint: mix((colors) => colors.faint),
      error: mix((colors) => colors.error),
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors {
    final theme = Theme.of(this);
    return theme.extension<AppColors>() ?? AppColors.of(theme.brightness);
  }
}
