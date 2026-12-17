import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// KaamNow's look: a deep navy background, soft outlined cards, and gold for actions and highlights.
/// Dark is the default; the sun / moon button in the top bar switches to the light version.
class KaamColors {
  static const gold = Color(0xFFE0AE2E);
  static const goldDeep = Color(0xFFB8901F);
  static const onGold = Color(0xFF1A1405);

  // Dark
  static const navy = Color(0xFF080C15);
  static const navyCard = Color(0xFF0F1420);
  static const navyRaised = Color(0xFF151B28);
  static const navyBorder = Color(0xFF1F2636);
  static const slate = Color(0xFF1E293B);
  static const textMuted = Color(0xFF9AA3B2);
  static const online = Color(0xFF22C55E);

  // Light
  static const paper = Color(0xFFF7F6F2);
  static const paperBorder = Color(0xFFE6E2D8);
  static const ink = Color(0xFF0F1420);
}

ThemeData kaamTheme(Brightness brightness, {bool urdu = false}) {
  final dark = brightness == Brightness.dark;
  final bg = dark ? KaamColors.navy : KaamColors.paper;
  final card = dark ? KaamColors.navyCard : Colors.white;
  final border = dark ? KaamColors.navyBorder : KaamColors.paperBorder;
  final text = dark ? Colors.white : KaamColors.ink;
  final muted = dark ? KaamColors.textMuted : const Color(0xFF5B6475);

  final scheme = ColorScheme.fromSeed(seedColor: KaamColors.gold, brightness: brightness).copyWith(
    primary: dark ? KaamColors.gold : KaamColors.goldDeep,
    onPrimary: dark ? KaamColors.onGold : Colors.white,
    primaryContainer: dark ? const Color(0xFF2A2210) : const Color(0xFFFBF0D2),
    onPrimaryContainer: dark ? const Color(0xFFF5D98A) : const Color(0xFF3D2E05),
    secondary: dark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
    onSecondary: dark ? KaamColors.navy : Colors.white,
    secondaryContainer: dark ? KaamColors.slate : const Color(0xFFE8EBF0),
    onSecondaryContainer: dark ? Colors.white : KaamColors.ink,
    tertiary: KaamColors.online,
    surface: bg,
    onSurface: text,
    onSurfaceVariant: muted,
    surfaceContainerLowest: bg,
    surfaceContainerLow: dark ? const Color(0xFF0B101A) : Colors.white,
    surfaceContainer: card,
    surfaceContainerHigh: dark ? KaamColors.navyRaised : const Color(0xFFF1EFE9),
    surfaceContainerHighest: dark ? KaamColors.slate : const Color(0xFFEAE7DF),
    outline: dark ? const Color(0xFF3A4356) : const Color(0xFFC9C4B8),
    outlineVariant: border,
  );

  final rounded16 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  const pill = StadiumBorder();
  const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
  const buttonText = TextStyle(fontWeight: FontWeight.w700, fontSize: 15);

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    canvasColor: bg,
    dividerColor: border,
    // Nastaliq script needs room above and below the line.
    fontFamily: urdu ? 'NotoNastaliqUrdu' : null,
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(color: text, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.2,
          fontFamily: urdu ? 'NotoNastaliqUrdu' : null),
    ),
    cardTheme: CardThemeData(
      color: card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: border)),
    ),
    dividerTheme: DividerThemeData(color: border, space: 1),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.primary,
      subtitleTextStyle: TextStyle(color: muted, fontSize: 13, height: 1.4),
      shape: rounded16,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: pill,
        padding: buttonPadding,
        textStyle: buttonText,
        elevation: 0,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: scheme.secondaryContainer,
        foregroundColor: scheme.onSecondaryContainer,
        shape: pill,
        padding: buttonPadding,
        textStyle: buttonText,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: text,
        side: BorderSide(color: dark ? const Color(0xFF334155) : KaamColors.paperBorder),
        backgroundColor: dark ? KaamColors.slate.withValues(alpha: 0.55) : Colors.white,
        shape: pill,
        padding: buttonPadding,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: scheme.primary, shape: pill, textStyle: buttonText),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 6,
      shape: pill,
      extendedTextStyle: buttonText,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? KaamColors.navyRaised : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: TextStyle(color: muted),
      hintStyle: TextStyle(color: muted.withValues(alpha: 0.7)),
      prefixIconColor: muted,
      suffixIconColor: muted,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: border)),
      enabledBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: border)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: scheme.primary, width: 1.6)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: card,
      selectedColor: scheme.primaryContainer,
      side: BorderSide(color: border),
      shape: pill,
      labelStyle: TextStyle(color: text, fontWeight: FontWeight.w600, fontSize: 13),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? const Color(0xFF0B101A) : Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primaryContainer,
      elevation: 0,
      height: 66,
      iconTheme: WidgetStateProperty.resolveWith((s) =>
          IconThemeData(color: s.contains(WidgetState.selected) ? scheme.primary : muted)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? scheme.primary : muted)),
    ),
    navigationDrawerTheme: NavigationDrawerThemeData(
      backgroundColor: dark ? const Color(0xFF0B101A) : Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primaryContainer,
      indicatorShape: rounded16,
      iconTheme: WidgetStateProperty.resolveWith((s) =>
          IconThemeData(color: s.contains(WidgetState.selected) ? scheme.primary : muted, size: 22)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
          fontSize: 14,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? scheme.primary : text)),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: dark ? const Color(0xFF0B101A) : Colors.white,
      indicatorColor: scheme.primaryContainer,
      selectedIconTheme: IconThemeData(color: scheme.primary),
      unselectedIconTheme: IconThemeData(color: muted),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: scheme.primary,
      unselectedLabelColor: muted,
      indicatorColor: scheme.primary,
      dividerColor: border,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: border)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: card,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: dark ? KaamColors.navyRaised : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: border)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: dark ? KaamColors.slate : KaamColors.ink,
      contentTextStyle: const TextStyle(color: Colors.white),
      actionTextColor: KaamColors.gold,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
    badgeTheme: const BadgeThemeData(backgroundColor: KaamColors.gold, textColor: KaamColors.onGold),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? scheme.onPrimary : muted),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? scheme.primary : (dark ? KaamColors.slate : const Color(0xFFE2E0D9))),
    ),
  );

  final textTheme = base.textTheme.copyWith(
    headlineLarge: base.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
    headlineMedium: base.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.4),
    headlineSmall: base.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3),
    titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
    titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    titleSmall: base.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.45),
    bodySmall: base.textTheme.bodySmall?.copyWith(color: muted),
  );
  final themed = base.copyWith(textTheme: textTheme);
  if (!urdu) return themed;
  return themed.copyWith(textTheme: themed.textTheme.apply(heightFactor: 1.0, heightDelta: 0.35));
}

/// Dark or light, remembered on this device. Dark is the default.
class ThemeController extends ChangeNotifier {
  ThemeController({bool dark = true, this.prefs}) {
    _dark = dark;
  }

  static const _key = 'kaamnow.theme';
  final SharedPreferences? prefs;
  late bool _dark;

  bool get isDark => _dark;
  ThemeMode get mode => _dark ? ThemeMode.dark : ThemeMode.light;

  static Future<ThemeController> open() async {
    final prefs = await SharedPreferences.getInstance();
    return ThemeController(dark: prefs.getString(_key) != 'light', prefs: prefs);
  }

  Future<void> toggle() async {
    _dark = !_dark;
    notifyListeners();
    await prefs?.setString(_key, _dark ? 'dark' : 'light');
  }
}

/// The sun / moon button in the top bar. Does nothing visible where no [ThemeController] is provided.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeController? controller;
    try {
      controller = Provider.of<ThemeController>(context);
    } on ProviderNotFoundException {
      return const SizedBox.shrink();
    }
    final dark = controller.isDark;
    return IconButton(
      key: const Key('theme-toggle'),
      tooltip: dark ? 'Light mode' : 'Dark mode',
      onPressed: controller.toggle,
      style: IconButton.styleFrom(
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, color: KaamColors.gold, size: 20),
    );
  }
}

/// The KN logo tile: a white rounded square with the monogram, as in the top bar.
class KaamLogo extends StatelessWidget {
  const KaamLogo({super.key, this.size = 38});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * 0.28),
          border: Border.all(color: const Color(0x22000000)),
        ),
        child: Text.rich(
          TextSpan(children: [
            TextSpan(text: 'K', style: TextStyle(color: const Color(0xFF16307A), fontSize: size * 0.44)),
            TextSpan(text: 'N', style: TextStyle(color: KaamColors.goldDeep, fontSize: size * 0.44)),
          ]),
          textDirection: TextDirection.ltr,
          style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: -1, fontFamily: 'Roboto'),
        ),
      );
}

/// "Kaam" in the text colour and "Now" in gold, the way the name is written everywhere.
class KaamWordmark extends StatelessWidget {
  const KaamWordmark({super.key, required this.name, this.style});
  final String name;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.titleLarge;
    if (!name.endsWith('Now')) return Text(name, style: base?.copyWith(color: KaamColors.gold));
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: name.substring(0, name.length - 3)),
        const TextSpan(text: 'Now', style: TextStyle(color: KaamColors.gold)),
      ]),
      style: base,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// A rounded square holding an icon, used on category, step and feature cards.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.size = 46});
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1A1A14) : scheme.primaryContainer,
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: dark ? const Color(0xFF2E2A1C) : scheme.primaryContainer),
      ),
      child: Icon(icon, color: scheme.primary, size: size * 0.5),
    );
  }
}

/// A small rounded label: "SMART DISCOVERY", "Average time: ~3 minutes" and the like.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.gold = false, this.icon});
  final String text;
  final bool gold;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = gold ? scheme.primary : scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: gold ? scheme.primary.withValues(alpha: 0.10) : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: gold ? scheme.primary.withValues(alpha: 0.45) : scheme.outlineVariant),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 6)],
        Flexible(
          child: Text(text,
              style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.3)),
        ),
      ]),
    );
  }
}

/// A big centred page heading with one gold word or phrase, e.g. "How KaamNow works".
class HeroHeading extends StatelessWidget {
  const HeroHeading({super.key, required this.title, this.highlight, this.subtitle, this.badge});
  final String title;
  final String? highlight;
  final String? subtitle;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.headlineMedium;
    final spans = <TextSpan>[];
    final h = highlight;
    final at = h == null || h.isEmpty ? -1 : title.indexOf(h);
    if (at < 0) {
      spans.add(TextSpan(text: title));
    } else {
      spans
        ..add(TextSpan(text: title.substring(0, at)))
        ..add(TextSpan(text: h, style: const TextStyle(color: KaamColors.gold)))
        ..add(TextSpan(text: title.substring(at + h!.length)));
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 16),
      child: Column(children: [
        if (badge != null) ...[badge!, const SizedBox(height: 14)],
        Text.rich(TextSpan(children: spans), textAlign: TextAlign.center, style: style),
        if (subtitle != null) ...[
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Text(subtitle!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.5)),
          ),
        ],
      ]),
    );
  }
}

/// The round gold chat button with a green "online" dot, bottom right.
class SupportBubble extends StatelessWidget {
  const SupportBubble({super.key, required this.onPressed, this.tooltip});
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => Stack(clipBehavior: Clip.none, children: [
        FloatingActionButton(
          key: const Key('support-bubble'),
          heroTag: 'support-bubble',
          tooltip: tooltip,
          shape: const CircleBorder(),
          onPressed: onPressed,
          child: const Icon(Icons.support_agent_rounded),
        ),
        Positioned(
          right: 2,
          top: 2,
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: KaamColors.online,
              shape: BoxShape.circle,
              border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2),
            ),
          ),
        ),
      ]);
}
