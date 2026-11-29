import 'package:flutter/material.dart';

class MascotCard extends StatelessWidget {
  final String mood;
  final String title;
  final String message;
  final bool proteinDone;
  final bool waterDone;
  final bool exerciseUnlocked;
  final bool exerciseDone;

  const MascotCard({
    super.key,
    required this.mood,
    required this.title,
    required this.message,
    required this.proteinDone,
    required this.waterDone,
    required this.exerciseUnlocked,
    required this.exerciseDone,
  });

  @override
  Widget build(BuildContext context) {
    final isCelebrating = mood == 'celebrating';
    final isResting = mood == 'resting';

    final bgColor = isCelebrating
        ? const Color(0xFF173F39)
        : isResting
            ? const Color(0xFFFFF8F3)
            : Colors.white;
    final textColor = isCelebrating ? Colors.white : const Color(0xFF172926);
    final subColor = isCelebrating ? const Color(0xFFCDE0DB) : Colors.black54;

    final goals = <({String label, bool done})>[
      (label: 'Proteína', done: proteinDone),
      (label: 'Agua', done: waterDone),
      if (exerciseUnlocked) (label: 'Caminata 20m', done: exerciseDone),
    ];

    return Card(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: isCelebrating
            ? BorderSide.none
            : BorderSide(
                color: isResting ? const Color(0xFFF2D6C4) : const Color(0xFFE0E7E4),
              ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 64,
                  height: 64,
                  child: CustomPaint(painter: _MascotPainter(mood)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: isCelebrating
                              ? const Color(0xFFD7F06C).withValues(alpha: 0.2)
                              : const Color(0xFFEEF4F1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Ascle-Pet',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isCelebrating
                                ? const Color(0xFFE7FB95)
                                : const Color(0xFF173F39),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        message,
                        style: TextStyle(fontSize: 12, color: subColor, height: 1.3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: goals.map((g) {
                final chipBg = g.done
                    ? (isCelebrating ? const Color(0xFFD7F06C) : const Color(0xFF1B6759))
                    : (isCelebrating
                        ? Colors.white.withValues(alpha: 0.12)
                        : const Color(0xFFEEF2F0));
                final chipFg = g.done
                    ? (isCelebrating ? const Color(0xFF173F39) : Colors.white)
                    : (isCelebrating ? Colors.white70 : const Color(0xFF6A7874));
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: chipBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (g.done) ...[
                        Icon(Icons.check, size: 12, color: chipFg),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        g.label,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: chipFg),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  final String mood;

  _MascotPainter(this.mood);

  @override
  void paint(Canvas canvas, Size size) {
    final bodyColor = mood == 'celebrating'
        ? const Color(0xFFD7F06C)
        : mood == 'happy'
            ? const Color(0xFFBFE9D7)
            : mood == 'resting'
                ? const Color(0xFFFBD9BF)
                : const Color(0xFFD8ECE5);

    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.14, size.height * 0.22, size.width * 0.72, size.height * 0.64),
      const Radius.circular(22),
    );
    canvas.drawRRect(bodyRect, Paint()..color = bodyColor);

    // Sprout
    final sproutPaint = Paint()
      ..color = mood == 'celebrating' ? Colors.white : const Color(0xFF1B6759);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width * 0.54, size.height * 0.15), width: 14, height: 8),
      sproutPaint,
    );

    // Cheeks
    final cheekPaint = Paint()..color = const Color(0xFFF4A28C).withValues(alpha: 0.75);
    canvas.drawCircle(Offset(size.width * 0.30, size.height * 0.58), 4, cheekPaint);
    canvas.drawCircle(Offset(size.width * 0.70, size.height * 0.58), 4, cheekPaint);

    // Eyes & mouth
    final ink = Paint()
      ..color = const Color(0xFF173F39)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (mood == 'resting') {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(size.width * 0.38, size.height * 0.48), width: 9, height: 6),
        0,
        3.14,
        false,
        ink,
      );
      canvas.drawArc(
        Rect.fromCenter(center: Offset(size.width * 0.62, size.height * 0.48), width: 9, height: 6),
        0,
        3.14,
        false,
        ink,
      );
    } else {
      final dot = Paint()..color = const Color(0xFF173F39);
      canvas.drawCircle(Offset(size.width * 0.38, size.height * 0.48), 3.2, dot);
      canvas.drawCircle(Offset(size.width * 0.62, size.height * 0.48), 3.2, dot);
    }

    if (mood == 'celebrating' || mood == 'happy') {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(size.width * 0.50, size.height * 0.58), width: 14, height: 9),
        0.1,
        2.94,
        false,
        ink,
      );
    } else {
      canvas.drawLine(
        Offset(size.width * 0.44, size.height * 0.61),
        Offset(size.width * 0.56, size.height * 0.61),
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MascotPainter oldDelegate) => oldDelegate.mood != mood;
}
