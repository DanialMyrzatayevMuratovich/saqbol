import 'package:flutter/material.dart';

/// Flat illustration of the onboarding: a granddaughter helps her grandmother
/// with a phone that shows a green check. Drawn from the same shapes and
/// colours as the mockup (saqbol_ios.py, `illustration()`, a 353×220 frame),
/// so it stays sharp on every screen without an image file or an SVG package.
class FamilyIllustration extends StatelessWidget {
  const FamilyIllustration({super.key});

  static const size = Size(353, 220);

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: size.width / size.height,
        child: ClipRect(child: CustomPaint(painter: _FamilyPainter())),
      ),
    );
  }
}

class _FamilyPainter extends CustomPainter {
  static const _skin1 = Color(0xFFE8B796);
  static const _skin2 = Color(0xFFD9A07E);
  static const _hairGrey = Color(0xFFD6CFC6);
  static const _hairDark = Color(0xFF3B2F2A);
  static const _eye = Color(0xFF3B2F2A);
  static const _smile = Color(0xFF8A4B3A);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / FamilyIllustration.size.width);

    void oval(double x, double y, double w, double h, Color color, {double opacity = 1}) =>
        canvas.drawOval(Rect.fromLTWH(x, y, w, h), Paint()..color = color.withValues(alpha: opacity));
    void ring(double x, double y, double w, double h, Color color, double width) => canvas.drawOval(
        Rect.fromLTWH(x, y, w, h),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width);
    // Corner radii in the mockup's order: top-left, top-right, bottom-right, bottom-left.
    RRect rrect(double x, double y, double w, double h, List<double> r) => RRect.fromRectAndCorners(
          Rect.fromLTWH(x, y, w, h),
          topLeft: Radius.circular(r[0]),
          topRight: Radius.circular(r[1]),
          bottomRight: Radius.circular(r[2]),
          bottomLeft: Radius.circular(r[3]),
        );
    void box(double x, double y, double w, double h, Color color, List<double> r) =>
        canvas.drawRRect(rrect(x, y, w, h, r), Paint()..color = color);
    void line(String d, Color color, double width) => canvas.drawPath(
        _path(d),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    void shape(String d, Color color) => canvas.drawPath(_path(d), Paint()..color = color);

    oval(22, 6, 310, 232, const Color(0xFFF2E7D7));

    // Plant.
    box(26, 160, 34, 36, const Color(0xFFB9875F), const [4, 4, 10, 10]);
    line('M43 162 C42 140 44 122 52 106', const Color(0xFF4F8A6E), 3);
    shape('M44 140 C30 136 24 124 26 112 C38 114 46 124 44 140 Z', const Color(0xFF5E9A7A));
    shape('M47 124 C56 112 68 110 76 114 C70 126 58 130 47 124 Z', const Color(0xFF6FAE8A));

    // Grandmother.
    oval(88, 48, 76, 50, _hairGrey);
    oval(112, 34, 30, 26, _hairGrey);
    box(70, 122, 114, 92, const Color(0xFFC8664A), const [52, 52, 8, 8]);
    box(108, 120, 38, 14, const Color(0xFFF6E7DA), const [7, 7, 7, 7]);
    oval(96, 60, 62, 66, _skin1);
    oval(100, 98, 12, 8, const Color(0xFFE79A86), opacity: 0.6);
    oval(142, 98, 12, 8, const Color(0xFFE79A86), opacity: 0.6);
    ring(104, 84, 18, 14, const Color(0xFF5F5A52), 1.6);
    ring(131, 84, 18, 14, const Color(0xFF5F5A52), 1.6);
    line('M122 90 L131 90', const Color(0xFF5F5A52), 1.6);
    oval(111, 89, 4, 4, _eye);
    oval(138, 89, 4, 4, _eye);
    line('M117 110 C122 114 131 114 136 110', _smile, 2.2);

    // Granddaughter.
    box(196, 48, 78, 108, _hairDark, const [39, 39, 39, 39]);
    box(186, 128, 106, 86, const Color(0xFF1D5C63), const [50, 50, 8, 8]);
    oval(206, 58, 58, 64, _skin2);
    shape('M205 90 C205 68 217 56 235 56 C253 56 265 68 265 90 C257 78 245 71 234 74 C223 71 212 79 205 90 Z', _hairDark);
    oval(222, 88, 4, 4, _eye);
    oval(244, 88, 4, 4, _eye);
    line('M226 104 C231 108 239 108 244 104', _smile, 2.2);
    oval(205, 98, 6, 6, const Color(0xFFE0A800));

    // The phone in their hands.
    box(160, 124, 38, 64, const Color(0xFF22201C), const [8, 8, 8, 8]);
    box(163, 129, 32, 54, const Color(0xFFDDEBEC), const [5, 5, 5, 5]);
    line('M171 157 L177 163 L187 151', const Color(0xFF06703F), 3.2);
    oval(150, 160, 24, 18, _skin1);
    oval(186, 150, 24, 18, _skin2);

    // Table and tea.
    box(10, 198, 333, 14, const Color(0xFFC9A27E), const [7, 7, 7, 7]);
    box(296, 172, 28, 26, const Color(0xFFFFFFFF), const [3, 3, 9, 9]);
    canvas.drawRRect(
      rrect(296, 172, 28, 26, const [3, 3, 9, 9]),
      Paint()
        ..color = const Color(0xFFE8E2D8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    ring(318, 177, 14, 12, const Color(0xFFE8E2D8), 2.5);
    line('M304 166 C300 160 308 156 304 150', const Color(0xFFCDBEA9), 2);
    line('M314 166 C310 160 318 156 314 150', const Color(0xFFCDBEA9), 2);
  }

  /// Absolute M, L, C and Z commands, which is all the mockup's paths use.
  static Path _path(String d) {
    final tokens = d.trim().split(RegExp(r'\s+'));
    final path = Path();
    var i = 0;
    double next() => double.parse(tokens[i++]);
    while (i < tokens.length) {
      switch (tokens[i++]) {
        case 'M':
          path.moveTo(next(), next());
        case 'L':
          path.lineTo(next(), next());
        case 'C':
          path.cubicTo(next(), next(), next(), next(), next(), next());
        case 'Z':
          path.close();
      }
    }
    return path;
  }

  @override
  bool shouldRepaint(_FamilyPainter oldDelegate) => false;
}
