import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Cảm xúc của Miu — trùng với enum `emotion` mà server trả về.
enum CatMood { neutral, happy, excited, thinking, sad, surprised, sleepy, love }

CatMood catMoodFrom(String s) => CatMood.values.firstWhere(
      (m) => m.name == s,
      orElse: () => CatMood.neutral,
    );

/// Nhân vật mèo chibi vẽ hoàn toàn bằng CustomPainter (không cần asset).
/// Hệ toạ độ gốc 320x300, scale theo kích thước widget.
class CatCharacter extends StatefulWidget {
  const CatCharacter({
    super.key,
    required this.mood,
    required this.talking,
    this.onTap,
  });

  final CatMood mood;
  final bool talking;
  final VoidCallback? onTap;

  @override
  State<CatCharacter> createState() => _CatCharacterState();
}

class _CatCharacterState extends State<CatCharacter>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final Stopwatch _clock = Stopwatch()..start();
  final _repaint = ValueNotifier<int>(0);
  final _rnd = Random();

  double _blinkAt = -10;
  double _nextBlinkAt = 2.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) {
      final t = _clock.elapsedMicroseconds / 1e6;
      if (t >= _nextBlinkAt) {
        _blinkAt = t;
        _nextBlinkAt = t + 2.5 + _rnd.nextDouble() * 3.5;
      }
      _repaint.value++;
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AspectRatio(
        aspectRatio: 320 / 300,
        child: CustomPaint(
          painter: _CatPainter(
            repaint: _repaint,
            clock: _clock,
            mood: widget.mood,
            talking: widget.talking,
            blinkAt: () => _blinkAt,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- màu sắc

const _fur = Color(0xFFF5AE5C);
const _furDark = Color(0xFFE58F45);
const _cream = Color(0xFFFFF3E0);
const _paw = Color(0xFFF7BC77);
const _innerEar = Color(0xFFFFC7B0);
const _ink = Color(0xFF3E2E23);
const _blushC = Color(0xFFFFA9A0);
const _whisker = Color(0xFFD99A66);
const _noseC = Color(0xFFE5735B);
const _mouthIn = Color(0xFF6E3226);
const _tongue = Color(0xFFFF9A8A);
const _heart = Color(0xFFFF6B81);
const _zzzC = Color(0xFF7FA8D9);
const _sparkle = Color(0xFFFFD34D);
const _thought = Color(0xFFB9C4D0);
const _tearC = Color(0xFF8FD3FF);

class _CatPainter extends CustomPainter {
  _CatPainter({
    required Listenable repaint,
    required this.clock,
    required this.mood,
    required this.talking,
    required this.blinkAt,
  }) : super(repaint: repaint);

  final Stopwatch clock;
  final CatMood mood;
  final bool talking;
  final double Function() blinkAt;

  Paint _fill(Color c) => Paint()..color = c;

  Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;

  void _oval(Canvas c, double cx, double cy, double rx, double ry, Paint p) {
    c.drawOval(
        Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
        p);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.elapsedMicroseconds / 1e6;
    canvas.scale(size.width / 320, size.height / 300);

    // bóng dưới chân (không nhún theo thân)
    _oval(canvas, 160, 292, 84, 9, _fill(const Color(0x1F7A5228)));

    // thân nhún lên xuống
    final bobPeriod =
        mood == CatMood.excited ? 0.55 : (mood == CatMood.sleepy ? 5.5 : 3.2);
    final bobAmp = mood == CatMood.excited ? 9.0 : 6.0;
    final bob = -bobAmp * 0.5 * (1 - cos(2 * pi * t / bobPeriod));
    canvas.translate(0, bob);

    _tail(canvas, t);
    _body(canvas);
    _head(canvas, t);
    _effects(canvas, t);
  }

  // ------------------------------------------------------------ đuôi & thân

  void _tail(Canvas c, double t) {
    final sway = 4.5 * (1 - cos(2 * pi * t / 3.0)) * pi / 180; // 0..9 độ
    c.save();
    c.translate(226, 256);
    c.rotate(sway);
    c.translate(-226, -256);
    final tail = Path()
      ..moveTo(226, 256)
      ..quadraticBezierTo(284, 250, 277, 204)
      ..quadraticBezierTo(272, 178, 248, 185);
    c.drawPath(tail, _stroke(_fur, 17));
    final tip = Path()
      ..moveTo(262, 214)
      ..quadraticBezierTo(268, 194, 250, 188);
    c.drawPath(tip, _stroke(_furDark, 17));
    c.restore();
  }

  void _body(Canvas c) {
    _oval(c, 160, 245, 72, 48, _fill(_fur));
    _oval(c, 160, 257, 42, 29, _fill(_cream));
    _oval(c, 126, 284, 17, 10, _fill(_paw));
    _oval(c, 194, 284, 17, 10, _fill(_paw));
  }

  // ------------------------------------------------------------------- đầu

  void _head(Canvas c, double t) {
    _ears(c, t);
    c.drawCircle(const Offset(160, 128), 86, _fill(_fur));
    _stripes(c);
    _oval(c, 160, 164, 50, 34, _fill(_cream)); // mõm

    // má hồng
    final blushOpacity = mood == CatMood.sad ? 0.3 : 0.65;
    final blushPaint = _fill(_blushC.withValues(alpha: blushOpacity));
    _oval(c, 103, 152, 12, 7, blushPaint);
    _oval(c, 217, 152, 12, 7, blushPaint);

    _whiskers(c);
    _eyes(c, t);
    _noseAndMouth(c, t);
  }

  void _ears(Canvas c, double t) {
    void ear(Path outer, Path inner, double cx, double cy, double phase,
        double period) {
      // giật tai thỉnh thoảng (cuối mỗi chu kỳ)
      final p = ((t + phase) % period) / period;
      double angle = 0;
      if (p > 0.92 && p < 0.97) {
        angle = -7 * sin((p - 0.92) / 0.05 * pi) * pi / 180;
      }
      c.save();
      c.translate(cx, cy);
      c.rotate(angle);
      c.translate(-cx, -cy);
      c.drawPath(outer, _fill(_fur));
      c.drawPath(inner, _fill(_innerEar));
      c.restore();
    }

    final lOuter = Path()
      ..moveTo(88, 80)
      ..lineTo(104, 16)
      ..lineTo(150, 52)
      ..close();
    final lInner = Path()
      ..moveTo(99, 66)
      ..lineTo(108, 32)
      ..lineTo(134, 52)
      ..close();
    final rOuter = Path()
      ..moveTo(232, 80)
      ..lineTo(216, 16)
      ..lineTo(170, 52)
      ..close();
    final rInner = Path()
      ..moveTo(221, 66)
      ..lineTo(212, 32)
      ..lineTo(186, 52)
      ..close();

    ear(lOuter, lInner, 119, 70, 0, 7);
    ear(rOuter, rInner, 201, 70, 3, 9);
  }

  void _stripes(Canvas c) {
    void stripe(double x, double y, double w, double h, double deg,
        double px, double py) {
      c.save();
      c.translate(px, py);
      c.rotate(deg * pi / 180);
      c.translate(-px, -py);
      c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h), Radius.circular(w / 2)),
        _fill(_furDark),
      );
      c.restore();
    }

    stripe(138, 46, 9, 22, -8, 142, 57);
    stripe(155, 40, 9, 24, 0, 159, 52);
    stripe(173, 46, 9, 22, 8, 178, 57);
  }

  void _whiskers(Canvas c) {
    final p = _stroke(_whisker, 3);
    c.drawLine(const Offset(66, 146), const Offset(100, 150), p);
    c.drawLine(const Offset(64, 160), const Offset(100, 160), p);
    c.drawLine(const Offset(70, 174), const Offset(102, 169), p);
    c.drawLine(const Offset(254, 146), const Offset(220, 150), p);
    c.drawLine(const Offset(256, 160), const Offset(220, 160), p);
    c.drawLine(const Offset(250, 174), const Offset(218, 169), p);
  }

  // ------------------------------------------------------------------- mắt

  void _eyes(Canvas c, double t) {
    switch (mood) {
      case CatMood.happy:
      case CatMood.excited:
        _arcEyes(c, up: true);
      case CatMood.sleepy:
        _arcEyes(c, up: false);
      case CatMood.surprised:
        for (final cx in [118.0, 202.0]) {
          c.drawCircle(Offset(cx, 124), 15, _fill(Colors.white));
          c.drawCircle(Offset(cx, 124), 15, _stroke(_ink, 3));
          c.drawCircle(Offset(cx, 126), 5.5, _fill(_ink));
        }
      case CatMood.love:
        final beat = 1 + 0.15 * (0.5 - 0.5 * cos(2 * pi * t / 1.0));
        for (final cx in [118.0, 202.0]) {
          c.save();
          c.translate(cx, 122);
          c.scale(beat);
          c.translate(-cx, -122);
          c.drawPath(_heartPath(cx, 122, 1.15), _fill(_heart));
          c.restore();
        }
      case CatMood.thinking:
        _normalEyes(c, t, dx: 4, dy: -6);
      case CatMood.sad:
        _normalEyes(c, t, dy: 4);
        c.drawLine(const Offset(101, 103), const Offset(130, 111),
            _stroke(_ink, 4));
        c.drawLine(const Offset(219, 103), const Offset(190, 111),
            _stroke(_ink, 4));
        _tear(c, t);
      case CatMood.neutral:
        _normalEyes(c, t);
    }
  }

  void _normalEyes(Canvas c, double t, {double dx = 0, double dy = 0}) {
    final blinking = (t - blinkAt()) >= 0 && (t - blinkAt()) < 0.14;
    final scaleY = blinking ? 0.1 : 1.0;
    for (final cx in [118.0, 202.0]) {
      c.save();
      c.translate(cx + dx, 124 + dy);
      c.scale(1, scaleY);
      c.translate(-cx, -124);
      _oval(c, cx, 124, 12, 15, _fill(_ink));
      c.drawCircle(Offset(cx - 4, 118), 4, _fill(Colors.white));
      c.drawCircle(Offset(cx + 4, 128), 2,
          _fill(Colors.white.withValues(alpha: 0.85)));
      c.restore();
    }
  }

  void _arcEyes(Canvas c, {required bool up}) {
    final yCtrl = up ? 111.0 : 133.0;
    final yEnd = up ? 127.0 : 122.0;
    for (final cx in [118.0, 202.0]) {
      final path = Path()
        ..moveTo(cx - 14, yEnd)
        ..quadraticBezierTo(cx, yCtrl, cx + 14, yEnd);
      c.drawPath(path, _stroke(_ink, 6));
    }
  }

  Path _heartPath(double cx, double cy, double s) {
    return Path()
      ..moveTo(cx, cy + 14 * s)
      ..cubicTo(cx - 16 * s, cy, cx - 10 * s, cy - 18 * s, cx, cy - 8 * s)
      ..cubicTo(cx + 10 * s, cy - 18 * s, cx + 16 * s, cy, cx, cy + 14 * s)
      ..close();
  }

  void _tear(Canvas c, double t) {
    final p = (t % 2.4) / 2.4;
    double opacity;
    if (p < 0.3) {
      opacity = p / 0.3;
    } else if (p < 0.8) {
      opacity = 1;
    } else {
      opacity = 1 - (p - 0.8) / 0.2;
    }
    final dy = p < 0.3 ? 0.0 : 8.0 * ((p - 0.3) / 0.5).clamp(0.0, 1.0);
    final path = Path()
      ..moveTo(208, 142 + dy)
      ..relativeQuadraticBezierTo(7, 10, 0, 15)
      ..relativeQuadraticBezierTo(-8, -5, 0, -15);
    c.drawPath(path, _fill(_tearC.withValues(alpha: opacity)));
  }

  // ---------------------------------------------------------------- miệng

  void _noseAndMouth(Canvas c, double t) {
    // mũi + nhân trung
    final nose = Path()
      ..moveTo(151, 155)
      ..quadraticBezierTo(160, 148, 169, 155)
      ..quadraticBezierTo(160, 166, 151, 155)
      ..close();
    c.drawPath(nose, _fill(_noseC));
    c.drawLine(const Offset(160, 162), const Offset(160, 169), _stroke(_ink, 3));

    if (talking) {
      // miệng nhép: scaleY dao động quanh mép trên (y=171)
      final s = 0.625 + 0.375 * cos(2 * pi * t / 0.3);
      c.save();
      c.translate(160, 171);
      c.scale(1, s);
      c.translate(-160, -171);
      _oval(c, 160, 181, 13, 10, _fill(_mouthIn));
      _oval(c, 160, 186, 7, 4.5, _fill(_tongue));
      c.restore();
      return;
    }

    switch (mood) {
      case CatMood.sad:
        final path = Path()
          ..moveTo(148, 184)
          ..quadraticBezierTo(160, 173, 172, 184);
        c.drawPath(path, _stroke(_ink, 4));
      case CatMood.surprised:
        c.drawCircle(const Offset(160, 180), 6, _fill(_mouthIn));
      default:
        final path = Path()
          ..moveTo(145, 169)
          ..quadraticBezierTo(152, 178, 160, 171)
          ..quadraticBezierTo(168, 178, 175, 169);
        c.drawPath(path, _stroke(_ink, 4));
    }
  }

  // ------------------------------------------------------------ hiệu ứng

  void _effects(Canvas c, double t) {
    switch (mood) {
      case CatMood.love:
        _floating(c, t, period: 2.2, rise: 26, items: [
          (const Offset(60, 78), 1.0, 0.0),
          (const Offset(256, 60), 0.7, 0.4),
          (const Offset(84, 38), 0.5, 0.9),
        ], draw: (canvas, pos, scale, opacity) {
          canvas.drawPath(_heartPath(pos.dx, pos.dy, scale * 0.8),
              _fill(_heart.withValues(alpha: opacity)));
        });
      case CatMood.sleepy:
        _floating(c, t, period: 2.8, rise: 18, items: [
          (const Offset(240, 60), 28.0, 0.0),
          (const Offset(264, 38), 20.0, 0.5),
          (const Offset(282, 22), 14.0, 1.0),
        ], draw: (canvas, pos, fontSize, opacity) {
          final tp = TextPainter(
            text: TextSpan(
              text: 'z',
              style: TextStyle(
                color: _zzzC.withValues(alpha: opacity),
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, pos);
        });
      case CatMood.excited:
        final stars = [
          (const Offset(64, 52), 8.0, 0.0),
          (const Offset(258, 42), 7.0, 0.3),
          (const Offset(94, 22), 5.0, 0.6),
          (const Offset(240, 88), 5.0, 0.15),
        ];
        for (final (pos, r, delay) in stars) {
          final p = ((t - delay) % 1.1) / 1.1;
          final opacity = 0.15 + 0.85 * (0.5 - 0.5 * cos(2 * pi * p));
          c.drawPath(
              _starPath(pos, r), _fill(_sparkle.withValues(alpha: opacity)));
        }
      case CatMood.thinking:
        final dots = [
          (const Offset(234, 60), 5.0, 0.0),
          (const Offset(249, 45), 7.0, 0.25),
          (const Offset(266, 27), 9.0, 0.5),
        ];
        for (final (pos, r, delay) in dots) {
          final p = ((t - delay) % 1.4) / 1.4;
          final opacity = 0.25 + 0.75 * (0.5 - 0.5 * cos(2 * pi * p));
          c.drawCircle(pos, r, _fill(_thought.withValues(alpha: opacity)));
        }
      default:
        break;
    }
  }

  /// Vẽ các item trôi lên và mờ dần theo chu kỳ (tim, Zzz).
  void _floating(
    Canvas c,
    double t, {
    required double period,
    required double rise,
    required List<(Offset, double, double)> items,
    required void Function(Canvas, Offset, double, double) draw,
  }) {
    for (final (pos, sizeParam, delay) in items) {
      final p = ((t - delay) % period) / period;
      final opacity = p < 0.28 ? p / 0.28 : 1 - (p - 0.28) / 0.72;
      draw(c, pos.translate(0, -rise * p), sizeParam,
          opacity.clamp(0.0, 1.0));
    }
  }

  Path _starPath(Offset center, double r) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final radius = i.isEven ? r : r * 0.28;
      final angle = i * pi / 4 - pi / 2;
      final point = center + Offset(cos(angle), sin(angle)) * radius;
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_CatPainter old) =>
      old.mood != mood || old.talking != talking;
}
