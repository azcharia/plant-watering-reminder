import 'dart:math';
import 'package:flutter/material.dart';
import 'package:simple_animations/simple_animations.dart';
import 'package:simple_animations/movie_tween/movie_tween.dart';
import 'package:simple_animations/animation_builder/loop_animation_builder.dart';

class Particle {
  late MovieTween tween;
  late double size;
  late double x;
  late double y;
  late double speed;
  late double startTime;

  Particle(Random random) {
    restart(random);
  }

  void restart(Random random) {
    x = random.nextDouble();
    y = 1.2;
    size = 0.02 + random.nextDouble() * 0.04;
    speed = 0.2 + random.nextDouble() * 0.4;
    startTime = random.nextDouble() * 2;
    tween =
        MovieTween()
          ..tween(
            'x',
            Tween(begin: x, end: x + (random.nextDouble() - 0.5) * 0.2),
            duration: const Duration(seconds: 2),
          )
          ..tween(
            'y',
            Tween(begin: y, end: -0.2),
            duration: const Duration(seconds: 2),
          )
          ..tween(
            'opacity',
            Tween(begin: 0.5, end: 0.0),
            duration: const Duration(seconds: 2),
          );
  }
}

class ParticlePainter extends CustomPainter {
  final List<Particle> particles;
  final double time;

  ParticlePainter(this.particles, this.time);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.2);
    for (final particle in particles) {
      final progress = ((time - particle.startTime) / 2.0).clamp(0.0, 1.0);
      final animation = particle.tween.transform(progress);
      final dx = animation.get('x') * size.width;
      final dy = animation.get('y') * size.height;
      paint.color = Colors.white.withOpacity(animation.get('opacity'));
      canvas.drawCircle(Offset(dx, dy), size.width * particle.size, paint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}

class ParticleBackground extends StatefulWidget {
  const ParticleBackground({super.key});

  @override
  State<ParticleBackground> createState() => _ParticleBackgroundState();
}

class _ParticleBackgroundState extends State<ParticleBackground> {
  final List<Particle> particles = List.generate(30, (i) => Particle(Random()));

  @override
  Widget build(BuildContext context) {
    return LoopAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 100.0),
      duration: const Duration(seconds: 100),
      builder: (context, value, child) {
        for (final particle in particles) {
          if (((value - particle.startTime) / 2.0) > 1.0) {
            particle.restart(Random());
          }
        }
        return CustomPaint(
          painter: ParticlePainter(particles, value),
          child: Container(),
        );
      },
    );
  }
}
