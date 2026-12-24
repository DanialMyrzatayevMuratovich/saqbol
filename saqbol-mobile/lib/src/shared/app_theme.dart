import 'package:flutter/material.dart';

/// Semantic colours of SaqBol, palette A «Тёплый дом» (design v2): a warm
/// cream light theme by default and a warm charcoal dark theme, with one brand
/// colour (pine) and verdict colours used only for verdicts. The values are
/// the mockup's COLORS tokens; widgets read them with `context.saq` and never
/// hard-code a hex value, so both themes stay in sync.
///
/// Every text pair keeps at least 4.5:1 (WCAG AA), checked in
/// test/verdict_contrast_test.dart. Verdict colours always come with an icon
/// and a word, so colour is never the only signal (red/green colour
/// blindness).
@immutable
class SaqColors extends ThemeExtension<SaqColors> {
  const SaqColors({
    required this.surfaceBackground,
    required this.surfaceCard,
    required this.borderCard,
    required this.borderField,
    required this.textPrimary,
    required this.textSecondary,
    required this.onBrand,
    required this.brand,
    required this.brandPressed,
    required this.brandTint,
    required this.scam,
    required this.scamTint,
    required this.suspicious,
    required this.suspiciousTint,
    required this.safe,
    required this.safeTint,
    required this.onVerdict,
    required this.marker,
    required this.cardShadow,
  });

  /// surface/background: the page.
  final Color surfaceBackground;

  /// surface/card: cards, fields, the tab bar.
  final Color surfaceCard;

  /// border/card: 1 px edge of cards and dividers.
  final Color borderCard;

  /// border/field: edge of text fields and unselected chips (3:1 on the page).
  final Color borderField;
  final Color textPrimary;
  final Color textSecondary;

  /// Text and icons on [brand].
  final Color onBrand;

  /// brand/default: buttons, links, the active tab.
  final Color brand;
  final Color brandPressed;

  /// brand/tint: the active tab, selected chips, info boxes.
  final Color brandTint;
  final Color scam;
  final Color scamTint;
  final Color suspicious;
  final Color suspiciousTint;
  final Color safe;
  final Color safeTint;

  /// Text and icons on a solid verdict colour (the call alert).
  final Color onVerdict;

  /// Background of the phrases that raised concern in a message.
  final Color marker;

  /// Soft shadow of white cards. Empty in the dark theme.
  final List<BoxShadow> cardShadow;

  // Names from the dark-navy theme, kept so code written for it still builds.
  @Deprecated('Use surfaceBackground')
  Color get background => surfaceBackground;
  @Deprecated('Use surfaceCard')
  Color get surface => surfaceCard;
  @Deprecated('Use brandTint, borderCard or surfaceBackground')
  Color get surfaceRaised => brandTint;
  @Deprecated('Use borderCard')
  Color get border => borderCard;
  @Deprecated('Use textPrimary')
  Color get text => textPrimary;
  @Deprecated('Use textSecondary')
  Color get muted => textSecondary;
  @Deprecated('Use brand')
  Color get accent => brand;
  @Deprecated('Use onBrand')
  Color get onAccent => onBrand;
  @Deprecated('Use suspicious')
  Color get amber => suspicious;

  static const light = SaqColors(
    surfaceBackground: Color(0xFFFBF8F3),
    surfaceCard: Color(0xFFFFFFFF),
    borderCard: Color(0xFFE8E2D8),
    borderField: Color(0xFF8C8478),
    textPrimary: Color(0xFF22201C),
    textSecondary: Color(0xFF5F5A52),
    onBrand: Color(0xFFFFFFFF),
    brand: Color(0xFF1D5C63),
    brandPressed: Color(0xFF154850),
    brandTint: Color(0xFFDDEBEC),
    scam: Color(0xFFB42318),
    scamTint: Color(0xFFFCEBE9),
    suspicious: Color(0xFF9A4A07),
    suspiciousTint: Color(0xFFFCF0E2),
    safe: Color(0xFF06703F),
    safeTint: Color(0xFFE5F3EA),
    onVerdict: Color(0xFFFFFFFF),
    marker: Color(0xFFFCE7A1),
    // SHADOW: 0 2 12, #22201C at 7 %.
    cardShadow: [BoxShadow(color: Color(0x1222201C), offset: Offset(0, 2), blurRadius: 12)],
  );

  static const dark = SaqColors(
    surfaceBackground: Color(0xFF1B1916),
    surfaceCard: Color(0xFF27241F),
    borderCard: Color(0xFF3A3631),
    borderField: Color(0xFF8F877B),
    textPrimary: Color(0xFFF3EFE8),
    textSecondary: Color(0xFFBDB5A9),
    onBrand: Color(0xFF1B1916),
    brand: Color(0xFF7DBDC4),
    brandPressed: Color(0xFFA3D3D8),
    brandTint: Color(0xFF203A3D),
    scam: Color(0xFFFF8F80),
    scamTint: Color(0xFF3D2421),
    suspicious: Color(0xFFF2B36A),
    suspiciousTint: Color(0xFF3A2D1D),
    safe: Color(0xFF6FCF98),
    safeTint: Color(0xFF1F3427),
    onVerdict: Color(0xFF1B1916),
    marker: Color(0xFF5A4A16),
    // Cards stand out by tone alone on the dark page.
    cardShadow: [],
  );

  @override
  SaqColors copyWith({
    Color? surfaceBackground,
    Color? surfaceCard,
    Color? borderCard,
    Color? borderField,
    Color? textPrimary,
    Color? textSecondary,
    Color? onBrand,
    Color? brand,
    Color? brandPressed,
    Color? brandTint,
    Color? scam,
    Color? scamTint,
    Color? suspicious,
    Color? suspiciousTint,
    Color? safe,
    Color? safeTint,
    Color? onVerdict,
    Color? marker,
    List<BoxShadow>? cardShadow,
  }) {
    return SaqColors(
      surfaceBackground: surfaceBackground ?? this.surfaceBackground,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      borderCard: borderCard ?? this.borderCard,
      borderField: borderField ?? this.borderField,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      onBrand: onBrand ?? this.onBrand,
      brand: brand ?? this.brand,
      brandPressed: brandPressed ?? this.brandPressed,
      brandTint: brandTint ?? this.brandTint,
      scam: scam ?? this.scam,
      scamTint: scamTint ?? this.scamTint,
      suspicious: suspicious ?? this.suspicious,
      suspiciousTint: suspiciousTint ?? this.suspiciousTint,
      safe: safe ?? this.safe,
      safeTint: safeTint ?? this.safeTint,
      onVerdict: onVerdict ?? this.onVerdict,
      marker: marker ?? this.marker,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  SaqColors lerp(ThemeExtension<SaqColors>? other, double t) {
    if (other is! SaqColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return SaqColors(
      surfaceBackground: mix(surfaceBackground, other.surfaceBackground),
      surfaceCard: mix(surfaceCard, other.surfaceCard),
      borderCard: mix(borderCard, other.borderCard),
      borderField: mix(borderField, other.borderField),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      onBrand: mix(onBrand, other.onBrand),
      brand: mix(brand, other.brand),
      brandPressed: mix(brandPressed, other.brandPressed),
      brandTint: mix(brandTint, other.brandTint),
      scam: mix(scam, other.scam),
      scamTint: mix(scamTint, other.scamTint),
      suspicious: mix(suspicious, other.suspicious),
      suspiciousTint: mix(suspiciousTint, other.suspiciousTint),
      safe: mix(safe, other.safe),
      safeTint: mix(safeTint, other.safeTint),
      onVerdict: mix(onVerdict, other.onVerdict),
      marker: mix(marker, other.marker),
      cardShadow: BoxShadow.lerpList(cardShadow, other.cardShadow, t) ?? const [],
    );
  }
}

extension SaqThemeContext on BuildContext {
  /// Falls back to the light palette under a theme without SaqBol colours (tests).
  SaqColors get saq => Theme.of(this).extension<SaqColors>() ?? SaqColors.light;
}

/// Spacing: 20 at the screen edges, 12–20 between blocks.
class Gap {
  const Gap._();

  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const screen = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

class Radii {
  const Radii._();

  /// Text fields.
  static const field = 12.0;

  /// 48 pt outline buttons and info boxes.
  static const small = 14.0;

  /// Cards and 56 pt buttons.
  static const card = 16.0;

  /// The two action tiles on Home and the 72 pt alert button.
  static const tile = 20.0;

  /// Top corners of the call alert sheet and bottom sheets.
  static const sheet = 24.0;

  @Deprecated('Use Radii.card')
  static const control = card;
}

/// Taller than the 48 pt minimum: many users are older people.
const kButtonHeight = 56.0;
const kButtonSecondaryHeight = 48.0;

/// “Stop checking” on the call screen.
const kButtonStopHeight = 64.0;

/// “Stop analysis” on the call alert: the one thing to press mid-call.
const kButtonAlertHeight = 72.0;

/// No touch target is smaller than this.
const kMinTapTarget = 44.0;

/// Text roles of the design (ROLES). Nunito is one variable font file: Flutter
/// maps `fontWeight` onto its `wght` axis (checked: text widths at w500 and
/// w800 match `FontVariation('wght', …)` exactly), so roles only set the
/// weight and a `copyWith(fontWeight: …)` keeps working. Letter spacing is 0
/// everywhere, as in the mockup, instead of Material's own 0.1–0.5.
class SaqType {
  const SaqType._();

  static const family = 'Nunito';

  static const title = TextStyle(fontFamily: family, letterSpacing: 0, fontSize: 28, fontWeight: FontWeight.w800, height: 1.25);
  static const verdict = TextStyle(fontFamily: family, letterSpacing: 0, fontSize: 24, fontWeight: FontWeight.w800, height: 1.25);
  static const stat = TextStyle(fontFamily: family, letterSpacing: 0, fontSize: 28, fontWeight: FontWeight.w800, height: 1.2);
  static const lead = TextStyle(fontFamily: family, letterSpacing: 0, fontSize: 19, fontWeight: FontWeight.w700, height: 1.35);
  static const body = TextStyle(fontFamily: family, letterSpacing: 0, fontSize: 17, fontWeight: FontWeight.w500, height: 1.45);
  static const bodyBold = TextStyle(fontFamily: family, letterSpacing: 0, fontSize: 17, fontWeight: FontWeight.w700, height: 1.45);
  static const small = TextStyle(fontFamily: family, letterSpacing: 0, fontSize: 15, fontWeight: FontWeight.w500, height: 1.45);
  static const smallBold = TextStyle(fontFamily: family, letterSpacing: 0, fontSize: 15, fontWeight: FontWeight.w700, height: 1.45);

  /// Only the labels under the numbers on Home.
  static const caption = TextStyle(fontFamily: family, letterSpacing: 0, fontSize: 14, fontWeight: FontWeight.w600, height: 1.35);
  static const tabActive = TextStyle(fontFamily: family, letterSpacing: 0, fontSize: 12, fontWeight: FontWeight.w800, height: 1.2);
  static const tab = TextStyle(fontFamily: family, letterSpacing: 0, fontSize: 12, fontWeight: FontWeight.w600, height: 1.2);

  /// Button labels: bold body text, tighter so the label sits centred.
  static const button = TextStyle(fontFamily: family, letterSpacing: 0, fontSize: 17, fontWeight: FontWeight.w700, height: 1.2);
}

/// The design's role names on top of the Material text theme, so screens say
/// `text.title` rather than remembering that it is `headlineMedium`.
extension SaqTextRoles on TextTheme {
  TextStyle get title => headlineMedium!;
  TextStyle get verdict => headlineSmall!;
  TextStyle get stat => displaySmall!;
  TextStyle get lead => titleLarge!;
  TextStyle get body => bodyLarge!;
  TextStyle get bodyBold => titleMedium!;
  TextStyle get small => bodyMedium!;
  TextStyle get smallBold => titleSmall!;
  TextStyle get caption => bodySmall!;
  TextStyle get tab => labelMedium!;
  TextStyle get tabActive => labelSmall!;
}

ThemeData buildAppTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? SaqColors.dark : SaqColors.light;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.brand,
    onPrimary: c.onBrand,
    primaryContainer: c.brandTint,
    onPrimaryContainer: c.brand,
    secondary: c.brand,
    onSecondary: c.onBrand,
    error: c.scam,
    onError: c.onVerdict,
    surface: c.surfaceCard,
    onSurface: c.textPrimary,
    onSurfaceVariant: c.textSecondary,
    surfaceContainerHighest: c.brandTint,
    outline: c.borderField,
    outlineVariant: c.borderCard,
    inverseSurface: c.textPrimary,
    onInverseSurface: c.surfaceBackground,
  );

  final text = TextTheme(
    headlineMedium: SaqType.title.copyWith(color: c.textPrimary),
    headlineSmall: SaqType.verdict.copyWith(color: c.textPrimary),
    displaySmall: SaqType.stat.copyWith(color: c.textPrimary),
    titleLarge: SaqType.lead.copyWith(color: c.textPrimary),
    titleMedium: SaqType.bodyBold.copyWith(color: c.textPrimary),
    titleSmall: SaqType.smallBold.copyWith(color: c.textPrimary),
    bodyLarge: SaqType.body.copyWith(color: c.textPrimary),
    bodyMedium: SaqType.small.copyWith(color: c.textPrimary),
    bodySmall: SaqType.caption.copyWith(color: c.textSecondary),
    labelLarge: SaqType.button.copyWith(color: c.textPrimary),
    labelMedium: SaqType.tab.copyWith(color: c.textSecondary),
    labelSmall: SaqType.tabActive.copyWith(color: c.brand),
  );

  RoundedRectangleBorder rounded(double radius) =>
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
  OutlineInputBorder field(Color color, double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.field),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: SaqType.family,
    colorScheme: scheme,
    textTheme: text,
    scaffoldBackgroundColor: c.surfaceBackground,
    canvasColor: c.surfaceBackground,
    extensions: [c],
    iconTheme: IconThemeData(color: c.textPrimary, size: 24),
    appBarTheme: AppBarTheme(
      backgroundColor: c.surfaceBackground,
      foregroundColor: c.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.lead,
    ),
    cardTheme: CardThemeData(
      color: c.surfaceCard,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: BorderSide(color: c.borderCard),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surfaceCard,
      hintStyle: text.body.copyWith(color: c.textSecondary),
      labelStyle: text.body.copyWith(color: c.textSecondary),
      floatingLabelStyle: text.smallBold.copyWith(color: c.brand),
      contentPadding: const EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.l),
      border: field(c.borderField, 1),
      enabledBorder: field(c.borderField, 1),
      focusedBorder: field(c.brand, 2),
      errorBorder: field(c.scam, 1),
      focusedErrorBorder: field(c.scam, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return c.borderCard;
          if (states.contains(WidgetState.pressed)) return c.brandPressed;
          return c.brand;
        }),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled) ? c.textSecondary : c.onBrand,
        ),
        minimumSize: const WidgetStatePropertyAll(Size(0, kButtonHeight)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: Gap.screen)),
        textStyle: WidgetStatePropertyAll(text.labelLarge),
        shape: WidgetStatePropertyAll(rounded(Radii.card)),
        elevation: const WidgetStatePropertyAll(0),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.brand,
        backgroundColor: c.surfaceCard,
        disabledForegroundColor: c.textSecondary,
        minimumSize: const Size(0, kButtonSecondaryHeight),
        padding: const EdgeInsets.symmetric(horizontal: Gap.l),
        side: BorderSide(color: c.brand, width: 1.5),
        textStyle: text.labelLarge,
        shape: rounded(Radii.small),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.brand,
        minimumSize: const Size(kMinTapTarget, kMinTapTarget),
        textStyle: text.labelLarge,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? c.onBrand : c.borderField,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? c.brand : c.surfaceBackground,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? Colors.transparent : c.borderField,
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: c.textSecondary,
      titleTextStyle: text.bodyBold,
      subtitleTextStyle: text.small.copyWith(color: c.textSecondary),
      minVerticalPadding: Gap.m,
    ),
    dividerTheme: DividerThemeData(color: c.borderCard, space: 1, thickness: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.brand, linearTrackColor: c.brandTint),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.textPrimary,
      contentTextStyle: text.small.copyWith(color: c.surfaceBackground),
      behavior: SnackBarBehavior.floating,
      shape: rounded(Radii.field),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surfaceCard,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: c.borderField,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surfaceCard,
      surfaceTintColor: Colors.transparent,
      shape: rounded(Radii.tile),
    ),
    popupMenuTheme: PopupMenuThemeData(color: c.surfaceCard, surfaceTintColor: Colors.transparent),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? c.brand : Colors.transparent,
      ),
      checkColor: WidgetStatePropertyAll(c.onBrand),
      side: BorderSide(color: c.borderField, width: 1.5),
      shape: rounded(7),
    ),
  );
}
