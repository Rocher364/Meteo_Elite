import 'package:flutter/material.dart';
import 'dart:math' as math;

class WeatherParticlesPainter extends CustomPainter {
  final double animationValue;
  final Color color;

  WeatherParticlesPainter({required this.animationValue, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.12) // Ti transparans pou l pa kache tèks yo
      ..style = PaintingStyle.fill;

    final random = math.Random(42); // Seed fiks pou patikil yo pa sote chak segonn

    for (int i = 0; i < 12; i++) {
      // Kalkile pozisyon ak yon ti varyasyon selon animasyon an
      double x = random.nextDouble() * size.width;
      
      // Mouvman monte desann selon animationValue a
      double movement = math.sin(animationValue * math.pi * 2 + i) * 20;
      double y = (random.nextDouble() * size.height + movement);
      
      double radius = random.nextDouble() * 80 + 40;

      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant WeatherParticlesPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}