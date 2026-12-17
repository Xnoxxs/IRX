import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Locally generated, vector product illustrations (no third-party imagery).
/// Used whenever a listing has no uploaded photo. Illustrative only.
class PartIllustration extends StatelessWidget {
  const PartIllustration({super.key, required this.kind, this.imageUrl, this.radius = IrxRadius.control});

  final String? kind;
  final String? imageUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: ColoredBox(
        color: IrxColors.artBg,
        child: imageUrl != null
            ? Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (_, _, _) => _art(),
                loadingBuilder: (c, child, p) => p == null ? child : _art(),
              )
            : _art(),
      ),
    );
  }

  Widget _art() => SizedBox.expand(
        child: Semantics(
          label: 'Illustration of ${kind ?? 'industrial part'}',
          child: CustomPaint(painter: _PartPainter(kind ?? 'part')),
        ),
      );
}

class _PartPainter extends CustomPainter {
  _PartPainter(this.kind);
  final String kind;

  static const steel = Color(0xFF8A99A3);
  static const steelDark = Color(0xFF4A5A64);
  static const steelLight = Color(0xFFD5DEE2);
  static const rubber = Color(0xFF26323A);
  static const accent = IrxColors.green;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(s / 200);
    // soft floor shadow
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 62), width: 120, height: 18),
      Paint()..color = const Color(0x1F101D25),
    );
    switch (kind) {
      case 'bearing':
        _bearing(canvas);
      case 'belt':
        _belt(canvas);
      case 'pulley':
        _pulley(canvas);
      case 'motor':
        _motor(canvas);
      case 'pump':
        _pump(canvas);
      case 'valve':
        _valve(canvas);
      case 'hydraulic':
      case 'cylinder':
        _cylinder(canvas, hydraulic: kind == 'hydraulic');
      case 'sensor':
        _sensor(canvas);
      case 'electrical':
        _electrical(canvas);
      case 'fastener':
        _bolt(canvas);
      case 'gear':
        _gear(canvas);
      case 'chain':
        _chain(canvas);
      case 'coupling':
        _coupling(canvas);
      case 'shaft':
        _shaft(canvas);
      default:
        _gear(canvas);
    }
    canvas.restore();
  }

  Paint _fill(Color c) => Paint()..color = c;
  Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w;

  Paint _metal(Rect r) => Paint()
    ..shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [steelLight, steel, steelDark],
    ).createShader(r);

  void _bearing(Canvas c) {
    const o = Offset(0, -4);
    c.drawCircle(o, 58, _metal(Rect.fromCircle(center: o, radius: 58)));
    c.drawCircle(o, 46, _fill(rubber));
    c.drawCircle(o, 40, _stroke(const Color(0xFF3B4952), 2));
    c.drawCircle(o, 32, _metal(Rect.fromCircle(center: o, radius: 32)));
    c.drawCircle(o, 22, _fill(IrxColors.artBg));
    c.drawCircle(o, 22, _stroke(steelDark, 2));
  }

  void _belt(Canvas c) {
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, -4), width: 150, height: 92), const Radius.circular(46));
    c.drawRRect(r, _stroke(rubber, 14));
    final inner = r.deflate(9);
    final teeth = Paint()
      ..color = const Color(0xFF46545D)
      ..strokeWidth = 3;
    for (var x = -50.0; x <= 50; x += 10) {
      c.drawLine(Offset(x, inner.top), Offset(x, inner.top + 5), teeth);
      c.drawLine(Offset(x, inner.bottom), Offset(x, inner.bottom - 5), teeth);
    }
  }

  void _pulley(Canvas c) {
    const o = Offset(0, -4);
    c.drawCircle(o, 58, _metal(Rect.fromCircle(center: o, radius: 58)));
    for (final r in [50.0, 42.0]) {
      c.drawCircle(o, r, _stroke(steelDark, 3));
    }
    c.drawCircle(o, 22, _fill(const Color(0xFF6B7A84)));
    c.drawCircle(o, 10, _fill(IrxColors.artBg));
    c.drawRect(Rect.fromCenter(center: const Offset(0, -16), width: 6, height: 6), _fill(IrxColors.artBg));
  }

  void _motor(Canvas c) {
    final body = RRect.fromRectAndRadius(Rect.fromLTWH(-62, -42, 104, 76), const Radius.circular(10));
    c.drawRRect(body, _metal(body.outerRect));
    final fins = _stroke(steelDark, 2);
    for (var y = -32.0; y <= 26; y += 9) {
      c.drawLine(Offset(-54, y), Offset(34, y), fins);
    }
    c.drawRect(Rect.fromLTWH(42, -14, 28, 12), _metal(Rect.fromLTWH(42, -14, 28, 12)));
    final box = RRect.fromRectAndRadius(Rect.fromLTWH(-30, -60, 40, 20), const Radius.circular(4));
    c.drawRRect(box, _fill(const Color(0xFF3F6E8C)));
    c.drawRect(Rect.fromLTWH(-52, 34, 16, 14), _fill(steelDark));
    c.drawRect(Rect.fromLTWH(20, 34, 16, 14), _fill(steelDark));
  }

  void _pump(Canvas c) {
    c.drawCircle(const Offset(-14, 0), 44, _fill(const Color(0xFF2F6F9F)));
    c.drawCircle(const Offset(-14, 0), 44, _stroke(const Color(0xFF1D4A6B), 3));
    c.drawCircle(const Offset(-14, 0), 14, _metal(Rect.fromCircle(center: const Offset(-14, 0), radius: 14)));
    c.drawRect(Rect.fromLTWH(-24, -70, 20, 28), _fill(const Color(0xFF2F6F9F)));
    c.drawRect(Rect.fromLTWH(-32, -74, 36, 8), _fill(steelDark));
    c.drawRect(Rect.fromLTWH(28, -8, 44, 16), _metal(Rect.fromLTWH(28, -8, 44, 16)));
    c.drawRect(Rect.fromLTWH(-52, 40, 76, 10), _fill(steelDark));
  }

  void _valve(Canvas c) {
    c.drawRect(Rect.fromLTWH(-76, -14, 152, 28), _metal(Rect.fromLTWH(-76, -14, 152, 28)));
    c.drawRect(Rect.fromLTWH(-80, -20, 10, 40), _fill(steelDark));
    c.drawRect(Rect.fromLTWH(70, -20, 10, 40), _fill(steelDark));
    c.drawCircle(Offset.zero, 30, _metal(Rect.fromCircle(center: Offset.zero, radius: 30)));
    c.drawRect(Rect.fromLTWH(-5, -54, 10, 26), _fill(steelDark));
    final lever = RRect.fromRectAndRadius(Rect.fromLTWH(-6, -62, 86, 12), const Radius.circular(6));
    c.drawRRect(lever, _fill(const Color(0xFFC0392B)));
  }

  void _cylinder(Canvas c, {required bool hydraulic}) {
    final barrel = RRect.fromRectAndRadius(Rect.fromLTWH(-78, -22, 110, 44), const Radius.circular(6));
    c.drawRRect(barrel, hydraulic ? _fill(const Color(0xFF2B4C66)) : _metal(barrel.outerRect));
    c.drawRect(Rect.fromLTWH(-84, -28, 14, 56), _fill(steelDark));
    c.drawRect(Rect.fromLTWH(26, -28, 14, 56), _fill(steelDark));
    c.drawRect(Rect.fromLTWH(40, -6, 46, 12), _metal(Rect.fromLTWH(40, -6, 46, 12)));
    c.drawCircle(const Offset(-50, -30), 6, _fill(hydraulic ? accent : const Color(0xFF3F6E8C)));
    c.drawCircle(const Offset(10, -30), 6, _fill(hydraulic ? accent : const Color(0xFF3F6E8C)));
  }

  void _sensor(Canvas c) {
    final body = RRect.fromRectAndRadius(Rect.fromLTWH(-70, -16, 100, 32), const Radius.circular(4));
    c.drawRRect(body, _metal(body.outerRect));
    final thread = _stroke(steelDark, 1.5);
    for (var x = -62.0; x <= 22; x += 6) {
      c.drawLine(Offset(x, -16), Offset(x + 3, 16), thread);
    }
    c.drawRect(Rect.fromLTWH(-80, -14, 10, 28), _fill(const Color(0xFF3F6E8C)));
    c.drawRect(Rect.fromLTWH(30, -10, 22, 20), _fill(rubber));
    final cable = Path()
      ..moveTo(52, 0)
      ..cubicTo(72, 0, 70, 40, 90, 40);
    c.drawPath(cable, _stroke(rubber, 6));
    c.drawCircle(const Offset(40, -14), 3, _fill(const Color(0xFFF2B233)));
  }

  void _electrical(Canvas c) {
    final box = RRect.fromRectAndRadius(Rect.fromLTWH(-44, -60, 88, 112), const Radius.circular(6));
    c.drawRRect(box, _fill(const Color(0xFFE4E8EA)));
    c.drawRRect(box, _stroke(const Color(0xFF9AA7AE), 2));
    for (var i = 0; i < 3; i++) {
      c.drawCircle(Offset(-24.0 + i * 24, -44), 6, _fill(steelDark));
      c.drawCircle(Offset(-24.0 + i * 24, 38), 6, _fill(steelDark));
    }
    final face = RRect.fromRectAndRadius(Rect.fromLTWH(-28, -24, 56, 44), const Radius.circular(4));
    c.drawRRect(face, _fill(const Color(0xFF3B4952)));
    c.drawRect(Rect.fromLTWH(-8, -14, 16, 24), _fill(accent));
  }

  void _bolt(Canvas c) {
    final head = Path();
    for (var i = 0; i < 6; i++) {
      final a = math.pi / 3 * i;
      final p = Offset(-48 + 26 * math.cos(a), 26 * math.sin(a) * 0.9);
      i == 0 ? head.moveTo(p.dx, p.dy) : head.lineTo(p.dx, p.dy);
    }
    head.close();
    c.drawRect(Rect.fromLTWH(-30, -12, 112, 24), _metal(Rect.fromLTWH(-30, -12, 112, 24)));
    final thread = _stroke(steelDark, 1.5);
    for (var x = 4.0; x <= 80; x += 6) {
      c.drawLine(Offset(x, -12), Offset(x + 4, 12), thread);
    }
    c.drawPath(head, _metal(const Rect.fromLTWH(-74, -26, 52, 52)));
    c.drawPath(head, _stroke(steelDark, 2));
  }

  void _gear(Canvas c) {
    const teeth = 16;
    final p = Path();
    for (var i = 0; i < teeth * 2; i++) {
      final a = math.pi * i / teeth;
      final r = i.isEven ? 60.0 : 50.0;
      final pt = Offset(r * math.cos(a), r * math.sin(a) - 4);
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    p.close();
    c.drawPath(p, _metal(const Rect.fromLTWH(-60, -64, 120, 120)));
    c.drawPath(p, _stroke(steelDark, 2));
    c.drawCircle(const Offset(0, -4), 18, _fill(IrxColors.artBg));
    c.drawCircle(const Offset(0, -4), 18, _stroke(steelDark, 2));
  }

  void _chain(Canvas c) {
    for (var i = 0; i < 5; i++) {
      final x = -72.0 + i * 36;
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(x, -16, 44, 32), const Radius.circular(16));
      c.drawRRect(r, _stroke(i.isEven ? steelDark : steel, 7));
      c.drawCircle(Offset(x + 8, 0), 5, _fill(steelLight));
    }
  }

  void _coupling(Canvas c) {
    c.drawRect(Rect.fromLTWH(-70, -40, 56, 80), _metal(Rect.fromLTWH(-70, -40, 56, 80)));
    c.drawRect(Rect.fromLTWH(14, -40, 56, 80), _metal(Rect.fromLTWH(14, -40, 56, 80)));
    c.drawRect(Rect.fromLTWH(-14, -34, 28, 68), _fill(const Color(0xFFE0A100)));
    c.drawRect(Rect.fromLTWH(-90, -8, 20, 16), _fill(steelDark));
    c.drawRect(Rect.fromLTWH(70, -8, 20, 16), _fill(steelDark));
  }

  void _shaft(Canvas c) {
    c.save();
    c.rotate(-0.35);
    final r = RRect.fromRectAndRadius(Rect.fromLTWH(-86, -12, 172, 24), const Radius.circular(12));
    c.drawRRect(r, _metal(r.outerRect));
    c.drawLine(const Offset(-80, -4), const Offset(80, -4), _stroke(Colors.white.withValues(alpha: 0.6), 3));
    c.restore();
  }

  @override
  bool shouldRepaint(_PartPainter old) => old.kind != kind;
}
