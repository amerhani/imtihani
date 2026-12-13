import 'package:flutter/material.dart';

import '../mathfmt.dart';

/// يعرض نصاً فيه كسور وجذور وأسس كما ستظهر في الورقة.
class MathText extends StatelessWidget {
  const MathText(this.text, {super.key, this.size = 18});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) =>
      _line(parseMath(text), size, Theme.of(context).colorScheme.onSurface);

  static Widget _line(List<MNode> nodes, double fs, Color color) {
    final out = <Widget>[];
    final cur = <Widget>[];
    void flush() {
      if (cur.isEmpty) return;
      out.add(cur.length == 1
          ? cur.first
          : Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: List<Widget>.of(cur))));
      cur.clear();
    }

    for (final n in nodes) {
      switch (n) {
        case MText(:final text):
          if (text.isEmpty) break;
          if (RegExp(r'^\s').hasMatch(text)) flush();
          final parts = text.split(RegExp(r'\s+'));
          for (var i = 0; i < parts.length; i++) {
            if (i > 0) flush();
            if (parts[i].isNotEmpty) {
              cur.add(Text(parts[i],
                  style: TextStyle(fontSize: fs, color: color)));
            }
          }
          if (RegExp(r'\s$').hasMatch(text)) flush();
        case MFrac(:final top, :final bottom):
          cur.add(Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: IntrinsicWidth(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Center(child: _line(top, fs * 0.9, color)),
                Container(height: 1.3, color: color),
                Center(child: _line(bottom, fs * 0.9, color)),
              ]),
            ),
          ));
        case MRoot(:final index, :final body):
          final k = fs * 0.85;
          cur.add(Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (index == 3)
                    Text('3',
                        style: TextStyle(fontSize: fs * 0.6, color: color)),
                  CustomPaint(
                    painter: _RootPainter(color, k),
                    child: Padding(
                      padding: EdgeInsets.only(left: k + 1, top: 3, right: 2),
                      child: _line(body, fs, color),
                    ),
                  ),
                ]),
          ));
        case MSup(:final body):
          cur.add(Transform.translate(
              offset: Offset(0, -fs * 0.38),
              child: _line(body, fs * 0.65, color)));
        case MSub(:final body):
          cur.add(Transform.translate(
              offset: Offset(0, fs * 0.22),
              child: _line(body, fs * 0.65, color)));
      }
    }
    flush();
    return Wrap(
      spacing: 3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: out,
    );
  }
}

class _RootPainter extends CustomPainter {
  _RootPainter(this.color, this.k);
  final Color color;
  final double k;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final path = Path()
      ..moveTo(0, size.height * 0.58)
      ..lineTo(k * 0.28, size.height * 0.52)
      ..lineTo(k * 0.58, size.height)
      ..lineTo(k, 0.6)
      ..lineTo(size.width, 0.6);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _RootPainter old) =>
      old.color != color || old.k != k;
}
