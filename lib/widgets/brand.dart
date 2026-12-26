import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// النون الحاضنة: the bowl of a noon holding its diamond dot.
class NoonMark extends StatelessWidget {
  const NoonMark({super.key, required this.size, this.bowl, this.dot});

  final double size;
  final Color? bowl, dot;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _NoonPainter(
      bowl ?? context.colors.primary,
      dot ?? context.colors.accent,
    ),
  );
}

class _NoonPainter extends CustomPainter {
  _NoonPainter(this.bowl, this.dot);
  final Color bowl, dot;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on the icon's 108 grid, showing the 28..80 window around the mark.
    final k = size.width / 52;
    canvas
      ..scale(k)
      ..translate(-28, -28);
    final path = Path()
      ..moveTo(32, 44.5)
      ..arcToPoint(
        const Offset(76, 49),
        radius: const Radius.circular(22),
        clockwise: false,
      )
      ..lineTo(67.5, 44.5)
      ..arcToPoint(
        const Offset(40.5, 49),
        radius: const Radius.circular(13.5),
        clockwise: true,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = bowl);
    final diamond = Path()
      ..moveTo(54, 44.5 - 6.6)
      ..lineTo(54 + 6.6, 44.5)
      ..lineTo(54, 44.5 + 6.6)
      ..lineTo(54 - 6.6, 44.5)
      ..close();
    canvas.drawPath(diamond, Paint()..color = dot);
  }

  @override
  bool shouldRepaint(_NoonPainter old) => old.bowl != bowl || old.dot != dot;
}

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 22, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    'طمأنينة',
    style: TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w700,
      height: 1.3,
      color: color ?? context.colors.ink,
    ),
  );
}

/// The verse the name comes from, shown quietly, with no explanation. The one
/// word that echoes the name takes the dawn colour.
class NameVerse extends StatelessWidget {
  const NameVerse({super.key, this.size = 21});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: '﴿أَلَا بِذِكْرِ اللَّهِ '),
              TextSpan(
                text: 'تَطْمَئِنُّ',
                style: TextStyle(color: c.accent),
              ),
              const TextSpan(text: ' الْقُلُوبُ﴾'),
            ],
          ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: kReadFont,
            // Any letter spacing pushes ayah numbers out of their marker.
            letterSpacing: 0,
            fontSize: size,
            height: 1.8,
            color: c.ink,
          ),
        ),
        Text('الرعد ٢٨', style: TextStyle(fontSize: 12, color: c.muted)),
      ],
    );
  }
}

class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.onTap,
    this.radius = 20,
    this.color,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final Color? color;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: color ?? c.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: color == null ? BorderSide(color: c.line) : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class ThinBar extends StatelessWidget {
  const ThinBar(
    this.value, {
    super.key,
    this.height = 4,
    this.track,
    this.color,
  });

  final double value;
  final double height;
  final Color? track, color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height),
    child: LinearProgressIndicator(
      value: value.clamp(0, 1),
      minHeight: height,
      backgroundColor: track ?? context.colors.line,
      color: color ?? context.colors.accent,
    ),
  );
}
