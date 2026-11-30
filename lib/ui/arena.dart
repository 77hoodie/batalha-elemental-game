import 'package:flutter/material.dart';
import '../game/element_battle_engine.dart';

const ink = Color(0xFF0B1120);
const panel = Color(0xFF162238);
const line = Color(0xFF30415C);
const mint = Color(0xFF6EE7C4);
const muted = Color(0xFFABBAD0);

ThemeData arenaTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: mint, brightness: Brightness.dark)
      .copyWith(primary: mint, onPrimary: ink, surface: panel, onSurface: const Color(0xFFF0F5FF));
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, scaffoldBackgroundColor: ink);
  return base.copyWith(
    appBarTheme: const AppBarTheme(backgroundColor: ink, foregroundColor: Colors.white, elevation: 0, centerTitle: false),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: ink,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: line)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16)),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(0, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), side: const BorderSide(color: line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
  );
}

class ArenaPage extends StatelessWidget {
  final List<Widget> children;
  const ArenaPage({super.key, required this.children});
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Container(
      decoration: const BoxDecoration(gradient: RadialGradient(center: Alignment(0.8, -0.9), radius: 1.4, colors: [Color(0xFF213A4D), ink])),
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 28), children: [
        Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children))),
      ]),
    ),
  );
}

class ArenaPanel extends StatelessWidget {
  final Widget child;
  final Color accent;
  final EdgeInsets padding;
  const ArenaPanel({super.key, required this.child, this.accent = line, this.padding = const EdgeInsets.all(16)});
  @override
  Widget build(BuildContext context) => Container(padding: padding,
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(20), border: Border.all(color: accent)), child: child);
}

class Eyebrow extends StatelessWidget {
  final String text;
  const Eyebrow(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Text(text, style: const TextStyle(color: mint, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.6));
}

extension ElementVisual on ElementType {
  Color get tint => switch (this) { ElementType.water => const Color(0xFF60B9FF), ElementType.fire => const Color(0xFFFF9A62), ElementType.air => const Color(0xFFC5B2FF), ElementType.earth => const Color(0xFFB8D775) };
  IconData get glyph => switch (this) { ElementType.water => Icons.water_drop_rounded, ElementType.fire => Icons.local_fire_department_rounded, ElementType.air => Icons.air_rounded, ElementType.earth => Icons.terrain_rounded };
  String get beats => switch (this) { ElementType.water => 'Fogo', ElementType.fire => 'Ar', ElementType.air => 'Terra', ElementType.earth => 'Água' };
}

class ElementOrb extends StatelessWidget {
  final ElementType? element;
  final double size;
  final bool locked;
  const ElementOrb({super.key, this.element, this.size = 52, this.locked = false});
  @override
  Widget build(BuildContext context) {
    final tint = element?.tint ?? muted;
    return Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle,
      gradient: RadialGradient(colors: [tint.withValues(alpha: .27), tint.withValues(alpha: .06)]), border: Border.all(color: tint.withValues(alpha: .55))),
      child: Icon(element?.glyph ?? (locked ? Icons.lock_outline : Icons.question_mark_rounded), color: tint, size: size * .53));
  }
}

class ScoreBoard extends StatelessWidget {
  final String left, right;
  final int a, b;
  const ScoreBoard({super.key, required this.left, required this.right, required this.a, required this.b});
  Widget side(String name, int score, Color tint) => Expanded(child: Column(children: [
    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: muted, fontWeight: FontWeight.w600)),
    const SizedBox(height: 4), Text('$score', style: TextStyle(fontSize: 46, height: 1.1, fontWeight: FontWeight.w900, color: tint)),
    const SizedBox(height: 8), Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(3, (i) => Container(width: 17, height: 5, margin: const EdgeInsets.symmetric(horizontal: 2), decoration: BoxDecoration(color: i < score ? tint : line, borderRadius: BorderRadius.circular(5)))))
  ]));
  @override
  Widget build(BuildContext context) => ArenaPanel(child: Row(children: [side(left, a, mint), const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('VS', style: TextStyle(color: muted, fontWeight: FontWeight.bold))), side(right, b, const Color(0xFFFFA77C))]));
}

class RulesPanel extends StatelessWidget {
  const RulesPanel({super.key});
  @override
  Widget build(BuildContext context) => ArenaPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Eyebrow('COMO JOGAR'), const SizedBox(height: 10),
    for (final e in ElementType.values) Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [Icon(e.glyph, color: e.tint, size: 19), const SizedBox(width: 8), Text('${e.label} vence ${e.beats}') ])),
    const SizedBox(height: 8), const Text('Elementos iguais e as duplas Água/Ar e Fogo/Terra empatam. O primeiro a marcar 3 pontos vence.', style: TextStyle(color: muted, height: 1.4)),
  ]));
}
