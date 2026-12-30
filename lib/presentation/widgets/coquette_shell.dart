import 'package:flutter/material.dart';

import '../../core/theme/arthania_theme.dart';

/// Latar belakang soft pastel gingham + bingkai card responsif.
/// Di layar desktop/web (> 540px), konten tetap rapi di tengah menyerupai
/// kartu mobile toko kawaii; di Android/iOS, memenuhi layar dengan nyaman.
class CoquetteShell extends StatelessWidget {
  const CoquetteShell({
    super.key,
    required this.child,
    this.maxWidth = 480,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    this.expandToFullHeight = false,
    this.useCardFrame = true,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;
  final bool expandToFullHeight;
  final bool useCardFrame;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth > maxWidth + 40;

    return Stack(
      children: [
        const Positioned.fill(child: _PastelGinghamBackground()),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Padding(
                padding: isWide ? padding : EdgeInsets.zero,
                child: useCardFrame
                    ? Container(
                        width: double.infinity,
                        height: expandToFullHeight ? double.infinity : null,
                        decoration: BoxDecoration(
                          color: ArthaniaColors.softWhite,
                          borderRadius:
                              isWide ? BorderRadius.circular(28) : BorderRadius.zero,
                          border: isWide
                              ? Border.all(
                                  color: ArthaniaColors.pastelPink,
                                  width: 1.5,
                                )
                              : null,
                          boxShadow: isWide
                              ? [
                                  BoxShadow(
                                    color: ArthaniaColors.berry
                                        .withValues(alpha: 0.12),
                                    blurRadius: 28,
                                    offset: const Offset(0, 12),
                                  ),
                                ]
                              : null,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: child,
                      )
                    : child,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PastelGinghamBackground extends StatelessWidget {
  const _PastelGinghamBackground();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _GinghamPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _GinghamPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFFFFF1F6);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final stripePaint = Paint()
      ..color = ArthaniaColors.pastelPink.withValues(alpha: 0.19);

    const cell = 38.0;
    for (double x = 0; x < size.width; x += cell * 2) {
      canvas.drawRect(Rect.fromLTWH(x, 0, cell, size.height), stripePaint);
    }
    for (double y = 0; y < size.height; y += cell * 2) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, cell), stripePaint);
    }

    // Sentuhan polkadot lembut seperti referensi `image_bf3b96.webp`
    final dotPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    const dotStep = 38.0;
    for (double y = dotStep / 2; y < size.height; y += dotStep) {
      final offsetX = ((y / dotStep).floor().isEven) ? 0.0 : dotStep / 2;
      for (double x = dotStep / 2 + offsetX; x < size.width; x += dotStep) {
        canvas.drawCircle(Offset(x, y), 3.2, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
