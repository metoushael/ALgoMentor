import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'theme.dart';

/// Effets visuels : « Complets » (flou + fond animé), « Légers » (fond animé), « Aucun ».
bool fxBlur(BuildContext c) =>
    prefs.value.effects == 'Complets' && !MediaQuery.of(c).disableAnimations;
bool fxMotion(BuildContext c) =>
    prefs.value.effects != 'Aucun' && !MediaQuery.of(c).disableAnimations;

class IosScrollBehavior extends MaterialScrollBehavior {
  const IosScrollBehavior();
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics();
  @override
  Widget buildOverscrollIndicator(
          BuildContext context, Widget child, ScrollableDetails details) =>
      child;
}

/// Carte en verre dépoli (translucide + flou).
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.radius = 28});
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // se reconstruit quand le thème ou les effets changent
    final blur = fxBlur(context);
    final shape = BorderRadius.circular(radius);
    final inner = Container(
      decoration: BoxDecoration(
        color: C.card.withValues(alpha: blur ? 0.62 : 1),
        borderRadius: shape,
        border: Border.all(
            color: (blur ? Colors.white : C.container)
                .withValues(alpha: blur ? 0.35 : 1)),
        boxShadow: blur
            ? null
            : const [
                BoxShadow(
                    color: Color(0x141F1B14),
                    blurRadius: 24,
                    offset: Offset(0, 8)),
              ],
      ),
      child: child,
    );
    if (!blur) return inner;
    return ClipRRect(
      borderRadius: shape,
      child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18), child: inner),
    );
  }
}

/// Fond de barre d'application : verre dépoli, ou couleur unie sans effets.
Widget glassBarBackground(BuildContext context) {
  Theme.of(context);
  if (!fxBlur(context)) return ColoredBox(color: C.bg);
  return ClipRect(
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      child: ColoredBox(color: C.bg.withValues(alpha: 0.55)),
    ),
  );
}

/// Apparition douce : fondu + léger glissement vers le haut.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.child, this.animate = true});
  final Widget child;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    if (!animate || !fxMotion(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 14), child: c),
      ),
      child: child,
    );
  }
}

/// Fond animé : de grandes taches de couleur qui dérivent lentement.
class Backdrop extends StatefulWidget {
  const Backdrop({super.key});
  @override
  State<Backdrop> createState() => _BackdropState();
}

class _BackdropState extends State<Backdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController anim = AnimationController(
      vsync: this, duration: const Duration(seconds: 30))
    ..repeat();

  @override
  void dispose() {
    anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    if (!fxMotion(context)) return ColoredBox(color: C.bg);
    return RepaintBoundary(
      child: CustomPaint(
        painter: _BlobPainter(anim),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _BlobPainter extends CustomPainter {
  _BlobPainter(this.t) : super(repaint: t);
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = C.bg);
    final a = t.value * 2 * math.pi;
    final dark = C.dark;
    final blobs = [
      (C.amber.withValues(alpha: dark ? 0.16 : 0.30), 0.25, 0.20, 0.55, 0.0),
      (
        (dark ? const Color(0xFF6A4FB3) : const Color(0xFFD6C8F7))
            .withValues(alpha: dark ? 0.22 : 0.45),
        0.80,
        0.45,
        0.60,
        2.1
      ),
      (
        (dark ? const Color(0xFF8A4A57) : const Color(0xFFF8CFD6))
            .withValues(alpha: dark ? 0.18 : 0.40),
        0.30,
        0.85,
        0.65,
        4.2
      ),
    ];
    final m = size.shortestSide < size.longestSide ? size.longestSide : size.shortestSide;
    for (final b in blobs) {
      final center = Offset(
        size.width * (b.$2 + 0.12 * math.sin(a + b.$5)),
        size.height * (b.$3 + 0.10 * math.cos(a * 1.3 + b.$5)),
      );
      final radius = m * b.$4 * 0.55;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(colors: [b.$1, b.$1.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }
  }

  @override
  bool shouldRepaint(_BlobPainter old) => false;
}
