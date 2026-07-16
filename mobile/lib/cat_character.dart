import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// 7 nhóm cảm xúc của Emotion System.
enum CatMoodGroup { neutral, positive, negative, angry, fear, tired, suspicion }

/// Cảm xúc của Miu — trùng với enum `emotion` mà server trả về
/// (7 nhóm / 28 trạng thái).
enum CatMood {
  // Nhóm 1 — Neutral & Attention
  neutral(CatMoodGroup.neutral),
  listening(CatMoodGroup.neutral),
  pondering(CatMoodGroup.neutral),
  focused(CatMoodGroup.neutral),
  // Nhóm 2 — Positive
  happy(CatMoodGroup.positive),
  laughing(CatMoodGroup.positive),
  glee(CatMoodGroup.positive),
  awe(CatMoodGroup.positive),
  love(CatMoodGroup.positive),
  // Nhóm 3 — Negative
  sad(CatMoodGroup.negative),
  crying(CatMoodGroup.negative),
  // Nhóm 4 — Angry / Frustration
  angry(CatMoodGroup.angry),
  furious(CatMoodGroup.angry),
  frustrated(CatMoodGroup.angry),
  annoyed(CatMoodGroup.angry),
  unimpressed(CatMoodGroup.angry),
  // Nhóm 5 — Fear & Anxiety
  worried(CatMoodGroup.fear),
  nervous(CatMoodGroup.fear),
  anxious(CatMoodGroup.fear),
  scared(CatMoodGroup.fear),
  shocked(CatMoodGroup.fear),
  surprised(CatMoodGroup.fear),
  // Nhóm 6 — Tired / Low Energy
  sleepy(CatMoodGroup.tired),
  tired(CatMoodGroup.tired),
  bored(CatMoodGroup.tired),
  // Nhóm 7 — Suspicion / Judgement
  skeptical(CatMoodGroup.suspicion),
  suspicious(CatMoodGroup.suspicion),
  squint(CatMoodGroup.suspicion);

  const CatMood(this.group);
  final CatMoodGroup group;
}

/// Tên cũ từ contract 8 cảm xúc — vẫn chấp nhận từ server/history cũ.
const _moodAliases = {
  'excited': CatMood.glee,
  'thinking': CatMood.pondering,
};

CatMood catMoodFrom(String s) =>
    _moodAliases[s] ??
    CatMood.values.firstWhere(
      (m) => m.name == s,
      orElse: () => CatMood.neutral,
    );

/// Khoảng (min, max) giây giữa hai lần chớp mắt — nhịp chớp theo cảm xúc.
(double, double) blinkRangeFor(CatMood m) => switch (m) {
      CatMood.awe || CatMood.anxious => (0.9, 1.8),
      CatMood.nervous || CatMood.scared => (1.2, 2.5),
      CatMood.focused || CatMood.squint || CatMood.bored => (6.0, 10.0),
      CatMood.listening || CatMood.unimpressed || CatMood.shocked => (5.0, 9.0),
      _ => (2.5, 6.0),
    };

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
        final (minB, maxB) = blinkRangeFor(widget.mood);
        _blinkAt = t;
        _nextBlinkAt = t + minB + _rnd.nextDouble() * (maxB - minB);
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
const _angerC = Color(0xFFFF6B6B);
const _shockC = Color(0xFFFFB94D);
const _questionC = Color(0xFFB9A8D9);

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

    // thân nhún lên xuống — nhịp theo cảm xúc
    final bobPeriod = switch (mood) {
      CatMood.glee => 0.55,
      CatMood.laughing => 0.4,
      CatMood.sleepy => 5.5,
      CatMood.crying => 5.0,
      CatMood.tired || CatMood.bored || CatMood.focused => 4.8,
      _ => 3.2,
    };
    final bobAmp = switch (mood) {
      CatMood.glee => 9.0,
      CatMood.laughing => 3.5,
      CatMood.shocked => 0.0, // đứng hình
      _ => 6.0,
    };
    final bob = -bobAmp * 0.5 * (1 - cos(2 * pi * t / bobPeriod));

    // rung lắc ngang: giận dữ / bực bội / run sợ
    final dx = switch (mood) {
      CatMood.furious => 3.0 * sin(2 * pi * t / 0.3),
      CatMood.frustrated => 1.5 * sin(2 * pi * t / 0.5),
      CatMood.anxious || CatMood.scared => 1.2 * sin(2 * pi * t / 0.18),
      _ => 0.0,
    };
    canvas.translate(dx, bob);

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
    final blushOpacity = switch (mood) {
      CatMood.sad || CatMood.crying || CatMood.worried => 0.3,
      _ when mood.group == CatMoodGroup.angry => 0.0,
      _ => 0.65,
    };
    final blushPaint = _fill(_blushC.withValues(alpha: blushOpacity));
    _oval(c, 103, 152, 12, 7, blushPaint);
    _oval(c, 217, 152, 12, 7, blushPaint);

    _whiskers(c);
    _eyes(c, t);
    _noseAndMouth(c, t);
  }

  void _ears(Canvas c, double t) {
    void ear(Path outer, Path inner, double cx, double cy, double phase,
        double period, double perkDeg) {
      // listening: tai vểnh cố định; còn lại giật tai thỉnh thoảng (cuối chu kỳ)
      double angle = 0;
      if (mood == CatMood.listening) {
        angle = perkDeg * pi / 180;
      } else {
        final p = ((t + phase) % period) / period;
        if (p > 0.92 && p < 0.97) {
          angle = -7 * sin((p - 0.92) / 0.05 * pi) * pi / 180;
        }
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

    ear(lOuter, lInner, 119, 70, 0, 7, -5);
    ear(rOuter, rInner, 201, 70, 3, 9, 5);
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
      // ---- Neutral & Attention ----
      case CatMood.neutral:
        _normalEyes(c, t);
      case CatMood.listening:
        _normalEyes(c, t, scale: 1.07);
      case CatMood.pondering:
        _normalEyes(c, t, dx: 4, dy: -6, scale: 0.94);
      case CatMood.focused || CatMood.squint:
        _squintEyes(c);

      // ---- Positive ----
      case CatMood.happy || CatMood.laughing || CatMood.glee:
        _arcEyes(c, up: true);
      case CatMood.awe:
        final beat = 1 + 0.08 * (0.5 - 0.5 * cos(2 * pi * t / 1.6));
        _wideEyes(c, beat);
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

      // ---- Negative ----
      case CatMood.sad:
        _normalEyes(c, t, dy: 4);
        _browsSad(c);
        _tear(c, t);
      case CatMood.crying:
        _shutEyes(c);
        _browsSad(c);

      // ---- Angry / Frustration ----
      case CatMood.angry:
        _normalEyes(c, t, dy: 3);
        _browsAngry(c);
      case CatMood.furious:
        _squintEyes(c);
        _browsAngry(c);
      case CatMood.frustrated:
        _normalEyes(c, t);
        _browsAngry(c);
      case CatMood.annoyed:
        _lidEyes(c, t, left: 0.5, right: 0.32);
      case CatMood.unimpressed:
        _lidEyes(c, t, left: 0.42, right: 0.55);

      // ---- Fear & Anxiety ----
      case CatMood.worried || CatMood.nervous || CatMood.anxious:
        _normalEyes(c, t);
        _browsSad(c);
      case CatMood.scared:
        _wideEyes(c, 1.0);
      case CatMood.shocked:
        _wideEyes(c, 1.15);
      case CatMood.surprised:
        _wideEyes(c, 1.0);

      // ---- Tired / Low Energy ----
      case CatMood.sleepy:
        _arcEyes(c, up: false);
      case CatMood.tired:
        _lidEyes(c, t, left: 0.5, right: 0.5);
      case CatMood.bored:
        _lidEyes(c, t, left: 0.58, right: 0.58);

      // ---- Suspicion / Judgement ----
      case CatMood.skeptical:
        _lidEyes(c, t, left: 0.45, right: 0);
        _browRaised(c);
      case CatMood.suspicious:
        _lidEyes(c, t, left: 0.45, right: 0.45, dx: -5);
    }
  }

  /// Mắt tròn mở to (surprised/shocked/scared/awe), scale điều chỉnh độ lớn.
  void _wideEyes(Canvas c, double scale) {
    for (final cx in [118.0, 202.0]) {
      c.save();
      c.translate(cx, 124);
      c.scale(scale);
      c.translate(-cx, -124);
      c.drawCircle(Offset(cx, 124), 15, _fill(Colors.white));
      c.drawCircle(Offset(cx, 124), 15, _stroke(_ink, 3));
      c.drawCircle(Offset(cx, 126), 5.5, _fill(_ink));
      c.restore();
    }
  }

  /// Mắt nheo thành khe ngang (focused/squint/furious).
  void _squintEyes(Canvas c) {
    final p = _stroke(_ink, 7);
    c.drawLine(const Offset(104, 124), const Offset(132, 124), p);
    c.drawLine(const Offset(188, 124), const Offset(216, 124), p);
  }

  /// Mắt nhắm chặt kiểu >< (crying).
  void _shutEyes(Canvas c) {
    final p = _stroke(_ink, 5)..strokeJoin = StrokeJoin.round;
    final left = Path()
      ..moveTo(106, 114)
      ..lineTo(130, 124)
      ..lineTo(106, 134);
    final right = Path()
      ..moveTo(214, 114)
      ..lineTo(190, 124)
      ..lineTo(214, 134);
    c.drawPath(left, p);
    c.drawPath(right, p);
  }

  /// Mắt thường + mí sụp che phần trên (0 = mở hết, 1 = nhắm hẳn).
  void _lidEyes(Canvas c, double t,
      {required double left, required double right, double dx = 0}) {
    _normalEyes(c, t, dx: dx);
    void lid(double cx, double f) {
      if (f <= 0) return;
      c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(cx - 15, 107, 30, 34 * f), const Radius.circular(6)),
        _fill(_fur),
      );
    }

    lid(118, left);
    lid(202, right);
  }

  /// Mày cụp (sad/worried/nervous/anxious/crying).
  void _browsSad(Canvas c) {
    c.drawLine(const Offset(101, 103), const Offset(130, 111), _stroke(_ink, 4));
    c.drawLine(const Offset(219, 103), const Offset(190, 111), _stroke(_ink, 4));
  }

  /// Mày xếch (angry/furious/frustrated).
  void _browsAngry(Canvas c) {
    c.drawLine(const Offset(100, 104), const Offset(133, 117), _stroke(_ink, 5));
    c.drawLine(const Offset(220, 104), const Offset(187, 117), _stroke(_ink, 5));
  }

  /// Một bên mày nhướn lên (skeptical).
  void _browRaised(Canvas c) {
    final path = Path()
      ..moveTo(186, 97)
      ..quadraticBezierTo(202, 86, 218, 97);
    c.drawPath(path, _stroke(_ink, 5));
  }

  void _normalEyes(Canvas c, double t,
      {double dx = 0, double dy = 0, double scale = 1}) {
    final blinking = (t - blinkAt()) >= 0 && (t - blinkAt()) < 0.14;
    final scaleY = blinking ? 0.1 : 1.0;
    for (final cx in [118.0, 202.0]) {
      c.save();
      c.translate(cx + dx, 124 + dy);
      c.scale(scale, scale * scaleY);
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
      // miệng mếu
      case CatMood.sad ||
            CatMood.crying ||
            CatMood.angry ||
            CatMood.furious:
        final path = Path()
          ..moveTo(148, 184)
          ..quadraticBezierTo(160, 173, 172, 184);
        c.drawPath(path, _stroke(_ink, 4));
      // miệng chữ O
      case CatMood.surprised || CatMood.awe:
        c.drawCircle(const Offset(160, 180), 6, _fill(_mouthIn));
      case CatMood.shocked:
        c.drawCircle(const Offset(160, 180), 8, _fill(_mouthIn));
      // miệng mím thẳng
      case CatMood.focused ||
            CatMood.annoyed ||
            CatMood.unimpressed ||
            CatMood.tired ||
            CatMood.bored ||
            CatMood.skeptical ||
            CatMood.suspicious ||
            CatMood.squint:
        c.drawLine(const Offset(148, 178), const Offset(172, 178),
            _stroke(_ink, 4));
      // miệng lượn sóng (lo lắng)
      case CatMood.worried ||
            CatMood.nervous ||
            CatMood.anxious ||
            CatMood.scared ||
            CatMood.frustrated:
        final path = Path()
          ..moveTo(146, 178)
          ..quadraticBezierTo(151, 172, 156, 178)
          ..quadraticBezierTo(161, 184, 166, 178)
          ..quadraticBezierTo(171, 172, 176, 178);
        c.drawPath(path, _stroke(_ink, 4));
      // cười há to
      case CatMood.laughing:
        final path = Path()
          ..moveTo(143, 172)
          ..quadraticBezierTo(160, 198, 177, 172)
          ..close();
        c.drawPath(path, _fill(_mouthIn));
        _oval(c, 160, 185, 7, 4, _fill(_tongue));
      // mặc định: cười mèo ω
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
      case CatMood.glee || CatMood.awe:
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
      case CatMood.pondering:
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
      case CatMood.crying:
        _fallingTear(c, t, x: 112, delay: 0);
        _fallingTear(c, t, x: 208, delay: 0.55);
      case CatMood.nervous || CatMood.anxious || CatMood.scared:
        _sweatDrop(c, t);
        if (mood == CatMood.scared) _shockLines(c, t);
      case CatMood.furious:
        _angerMark(c, t);
      case CatMood.shocked:
        _shockLines(c, t);
      case CatMood.suspicious:
        final p = (t % 1.6) / 1.6;
        final opacity = 0.25 + 0.75 * (0.5 - 0.5 * cos(2 * pi * p));
        final tp = TextPainter(
          text: TextSpan(
            text: '?',
            style: TextStyle(
              color: _questionC.withValues(alpha: opacity),
              fontSize: 36,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(c, const Offset(240, 28));
      default:
        break;
    }
  }

  /// Giọt nước mắt rơi liên tục dưới mắt (crying).
  void _fallingTear(Canvas c, double t, {required double x, required double delay}) {
    final p = ((t - delay) % 1.1) / 1.1;
    final opacity = p < 0.15 ? p / 0.15 : 1 - (p - 0.15) / 0.85;
    final dy = 26.0 * p;
    final path = Path()
      ..moveTo(x, 140 + dy)
      ..relativeQuadraticBezierTo(6, 9, 0, 14)
      ..relativeQuadraticBezierTo(-7, -5, 0, -14);
    c.drawPath(path, _fill(_tearC.withValues(alpha: opacity.clamp(0.0, 1.0))));
  }

  /// Giọt mồ hôi bên thái dương (nervous/anxious/scared).
  void _sweatDrop(Canvas c, double t) {
    final p = (t % 1.6) / 1.6;
    final opacity = p < 0.2 ? p / 0.2 : 1 - (p - 0.2) / 0.8;
    final dy = 14.0 * p;
    final path = Path()
      ..moveTo(247, 96 + dy)
      ..relativeQuadraticBezierTo(9, 12, 0, 18)
      ..relativeQuadraticBezierTo(-10, -6, 0, -18);
    c.drawPath(path, _fill(_tearC.withValues(alpha: opacity.clamp(0.0, 1.0))));
  }

  /// Dấu tức giận 💢 phía trên đầu (furious).
  void _angerMark(Canvas c, double t) {
    final p = (t % 0.7) / 0.7;
    final pulse = 1 + 0.12 * (0.5 - 0.5 * cos(2 * pi * p));
    final opacity = 0.5 + 0.5 * (0.5 - 0.5 * cos(2 * pi * p));
    c.save();
    c.translate(258, 46);
    c.scale(pulse);
    c.translate(-258, -46);
    final paint = _stroke(_angerC.withValues(alpha: opacity), 5);
    for (final seg in [
      [const Offset(248, 34), const Offset(251, 47)],
      [const Offset(268, 38), const Offset(269, 51)],
      [const Offset(244, 52), const Offset(256, 56)],
      [const Offset(262, 58), const Offset(275, 58)],
    ]) {
      c.drawLine(seg[0], seg[1], paint);
    }
    c.restore();
  }

  /// Tia giật mình quanh đầu (shocked/scared).
  void _shockLines(Canvas c, double t) {
    final p = (t % 0.5) / 0.5;
    final opacity = 0.15 + 0.85 * (0.5 - 0.5 * cos(2 * pi * p));
    final paint = _stroke(_shockC.withValues(alpha: opacity), 4);
    for (final seg in [
      [const Offset(58, 68), const Offset(42, 58)],
      [const Offset(64, 94), const Offset(46, 92)],
      [const Offset(262, 68), const Offset(278, 58)],
      [const Offset(256, 94), const Offset(274, 92)],
      [const Offset(82, 44), const Offset(70, 30)],
      [const Offset(238, 44), const Offset(250, 30)],
    ]) {
      c.drawLine(seg[0], seg[1], paint);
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
