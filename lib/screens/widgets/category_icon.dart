import 'package:flutter/material.dart';

Widget categoryIcon(String code, {double size = 40, required Color color}) {
  switch (code) {
    case 'yarn':
      return YarnConeIcon(size: size, color: color);
    case 'greige':
      return Icon(Icons.texture, size: size, color: color);
    case 'processed':
      return Icon(Icons.palette, size: size, color: color);
    case 'sku':
      return Icon(Icons.checkroom, size: size, color: color);
    case 'packaging':
      return Icon(Icons.inventory_2, size: size, color: color);
    case 'cut_pcs':
      return Icon(Icons.content_cut, size: size, color: color);
    case 'leftover':
      return Icon(Icons.recycling, size: size, color: color);
    case 'rejection':
      return Icon(Icons.report_gmailerrorred, size: size, color: color);
    case 'purchasing':
      return Icon(Icons.shopping_cart, size: size, color: color);
    default:
      return Icon(Icons.category, size: size, color: color);
  }
}

Color categoryColor(String code) {
  switch (code) {
    case 'yarn': return Colors.deepOrange;
    case 'greige': return Colors.brown;
    case 'processed': return Colors.purple;
    case 'sku': return Colors.pink;
    case 'packaging': return Colors.blueGrey;
    case 'purchasing': return Colors.green;
    default: return Colors.indigo;
  }
}

class YarnConeIcon extends StatelessWidget {
  final double size;
  final Color color;
  const YarnConeIcon({super.key, this.size = 40, required this.color});

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size, size), painter: _ConePainter(color));
}

class _ConePainter extends CustomPainter {
  final Color color;
  _ConePainter(this.color);

  @override
  void paint(Canvas canvas, Size s) {
    final fill = Paint()..color = color.withOpacity(0.15)..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.width * 0.05
      ..strokeCap = StrokeCap.round;

    final body = Path()
      ..moveTo(s.width * 0.38, s.height * 0.12)
      ..lineTo(s.width * 0.62, s.height * 0.12)
      ..lineTo(s.width * 0.88, s.height * 0.80)
      ..quadraticBezierTo(s.width * 0.5, s.height * 0.95, s.width * 0.12, s.height * 0.80)
      ..close();
    canvas.drawPath(body, fill);
    canvas.drawPath(body, stroke);

    // winding lines
    for (int i = 1; i <= 4; i++) {
      final t = i / 5;
      final y = s.height * (0.12 + 0.68 * t) + s.height * 0.03;
      final half = s.width * (0.12 + 0.26 * t);
      canvas.drawLine(Offset(s.width * 0.5 - half, y), Offset(s.width * 0.5 + half, y), stroke);
    }
    // top rim
    canvas.drawLine(Offset(s.width * 0.34, s.height * 0.08), Offset(s.width * 0.66, s.height * 0.08), stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}