import 'dart:math';
import 'package:flutter/material.dart';
import '../models/cut_result.dart';
import '../models/slab.dart';

class CutVisualizer extends StatelessWidget {
  final CutResult result;
  final Slab slab;

  const CutVisualizer({
    super.key,
    required this.result,
    required this.slab,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('切割示意图', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                if (slab.height <= 0 || slab.width <= 0) {
                  return const Center(child: Text('无效的板材尺寸'));
                }
                return AspectRatio(
                  aspectRatio: slab.width / slab.height,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade400),
                    ),
                    child: CustomPaint(
                      painter: _CutPainter(
                        slab: slab,
                        result: result,
                        productColors: Colors.primaries.map((c) => c.shade300).toList(),
                      ),
                      size: Size(constraints.maxWidth, constraints.maxHeight),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CutPainter extends CustomPainter {
  final Slab slab;
  final CutResult result;
  final List<Color> productColors;

  _CutPainter({
    required this.slab,
    required this.result,
    required this.productColors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = min(size.width / slab.width, size.height / slab.height);

    final slabPaint = Paint()
      ..color = Colors.grey.shade200
      ..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTWH(0, 0, slab.width * scale, slab.height * scale), slabPaint);

    for (int i = 0; i < result.placedProducts.length; i++) {
      final placed = result.placedProducts[i];
      final rect = Rect.fromLTWH(
        placed.x * scale,
        (slab.height - placed.y - placed.product.height) * scale,
        placed.product.width * scale,
        placed.product.height * scale,
      );

      final productPaint = Paint()
        ..color = productColors[i % productColors.length]
        ..style = PaintingStyle.fill;
      canvas.drawRect(rect, productPaint);

      final borderPaint = Paint()
        ..color = Colors.black54
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawRect(rect, borderPaint);

      _drawText(
        canvas,
        '${placed.product.width}x${placed.product.height}',
        rect.center,
        rect.width,
      );
    }

    if (!result.isSuccess && result.failedProducts.isNotEmpty) {
      final failedProduct = result.failedProducts.first;
      final failedRect = Rect.fromLTWH(
        0,
        size.height - (failedProduct.height * scale),
        failedProduct.width * scale,
        failedProduct.height * scale,
      );

      final dashedPaint = Paint()
        ..color = Colors.red
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      _drawDashedRect(canvas, failedRect, dashedPaint);
      
      _drawText(
        canvas,
        '无法放置\n${failedProduct.width}x${failedProduct.height}',
        failedRect.center,
        failedRect.width,
        color: Colors.red,
      );
    }
  }

  void _drawText(Canvas canvas, String text, Offset position, double maxWidth, {Color color = Colors.black}) {
    final textStyle = TextStyle(
      color: color,
      fontSize: min(12, maxWidth / 6),
      fontWeight: FontWeight.bold,
    );
    final textSpan = TextSpan(
      text: text,
      style: textStyle,
    );
    final textPainter = TextPainter(
      text: textSpan,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );
    textPainter.layout(minWidth: 0, maxWidth: maxWidth);
    final offset = Offset(position.dx - textPainter.width / 2, position.dy - textPainter.height / 2);
    textPainter.paint(canvas, offset);
  }

  void _drawDashedRect(Canvas canvas, Rect rect, Paint paint) {
    const double dashWidth = 5.0;
    const double dashSpace = 3.0;

    double startX = rect.left;
    while (startX < rect.right) {
      canvas.drawLine(Offset(startX, rect.top), Offset(min(startX + dashWidth, rect.right), rect.top), paint);
      startX += dashWidth + dashSpace;
    }
    startX = rect.left;
    while (startX < rect.right) {
      canvas.drawLine(Offset(startX, rect.bottom), Offset(min(startX + dashWidth, rect.right), rect.bottom), paint);
      startX += dashWidth + dashSpace;
    }
    double startY = rect.top;
    while (startY < rect.bottom) {
      canvas.drawLine(Offset(rect.left, startY), Offset(rect.left, min(startY + dashWidth, rect.bottom)), paint);
      startY += dashWidth + dashSpace;
    }
    startY = rect.top;
    while (startY < rect.bottom) {
      canvas.drawLine(Offset(rect.right, startY), Offset(rect.right, min(startY + dashWidth, rect.bottom)), paint);
      startY += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _CutPainter oldDelegate) {
    return oldDelegate.result != result || oldDelegate.slab != slab;
  }
}
