import 'package:flutter/material.dart';
import 'dart:math' as math;

class SparkleAnimation extends StatefulWidget {
  final Offset position;
  final Color color;
  final VoidCallback? onComplete;

  const SparkleAnimation({
    super.key,
    required this.position,
    this.color = Colors.yellowAccent,
    this.onComplete,
  });

  @override
  State<SparkleAnimation> createState() => _SparkleAnimationState();
}

class _SparkleAnimationState extends State<SparkleAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  final List<SparkleParticle> _particles = [];

  @override
  void initState() {
    super.initState();
    
    // Generate random particles
    final random = math.Random();
    for (int i = 0; i < 8; i++) {
      _particles.add(SparkleParticle(
        angle: (i * math.pi * 2 / 8) + random.nextDouble() * 0.3,
        distance: 15 + random.nextDouble() * 25,
        size: 2 + random.nextDouble() * 3,
      ));
    }

    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.3, curve: Curves.easeOut),
      ),
    );

    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.4, 1.0, curve: Curves.easeIn),
      ),
    );

    _controller.forward().then((_) {
      widget.onComplete?.call();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: widget.position.dx,
      top: widget.position.dy,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Opacity(
            opacity: _opacityAnimation.value,
            child: CustomPaint(
              size: const Size(80, 80),
              painter: _SparklePainter(
                particles: _particles,
                progress: _controller.value,
                scale: _scaleAnimation.value,
                color: widget.color,
              ),
            ),
          );
        },
      ),
    );
  }
}

class SparkleParticle {
  final double angle;
  final double distance;
  final double size;

  SparkleParticle({
    required this.angle,
    required this.distance,
    required this.size,
  });
}

class _SparklePainter extends CustomPainter {
  final List<SparkleParticle> particles;
  final double progress;
  final double scale;
  final Color color;

  _SparklePainter({
    required this.particles,
    required this.progress,
    required this.scale,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final center = Offset(size.width / 2, size.height / 2);

    // Draw center burst
    final burstSize = 8.0 * scale;
    canvas.drawCircle(center, burstSize, paint);

    // Draw sparkle particles
    for (final particle in particles) {
      final distance = particle.distance * progress;
      final x = center.dx + math.cos(particle.angle) * distance;
      final y = center.dy + math.sin(particle.angle) * distance;
      
      // Draw star shape
      _drawStar(
        canvas,
        Offset(x, y),
        particle.size * scale,
        paint,
      );
    }

    // Draw plus shapes
    _drawPlus(canvas, center, 12 * scale, paint);
  }

  void _drawStar(Canvas canvas, Offset center, double size, Paint paint) {
    final path = Path();
    const points = 4;
    
    for (int i = 0; i < points * 2; i++) {
      final angle = (i * math.pi / points);
      final radius = i.isEven ? size : size * 0.4;
      final x = center.dx + math.cos(angle) * radius;
      final y = center.dy + math.sin(angle) * radius;
      
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawPlus(Canvas canvas, Offset center, double size, Paint paint) {
    final paint2 = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    // Vertical line
    canvas.drawLine(
      Offset(center.dx, center.dy - size / 2),
      Offset(center.dx, center.dy + size / 2),
      paint2,
    );

    // Horizontal line
    canvas.drawLine(
      Offset(center.dx - size / 2, center.dy),
      Offset(center.dx + size / 2, center.dy),
      paint2,
    );
  }

  @override
  bool shouldRepaint(_SparklePainter oldDelegate) => true;
}
