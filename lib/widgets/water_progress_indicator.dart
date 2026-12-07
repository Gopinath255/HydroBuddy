import 'package:flutter/material.dart';

class WaterProgressIndicator extends StatelessWidget {
  final int currentMl;
  final int goalMl;

  const WaterProgressIndicator({
    super.key,
    required this.currentMl,
    required this.goalMl,
  });

  @override
  Widget build(BuildContext context) {
    final double progress = goalMl > 0 ? (currentMl / goalMl).clamp(0.0, 1.0) : 0.0;
    final int percentage = (progress * 100).toInt();

    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Circular Progress background and indicator
          SizedBox(
            width: 220,
            height: 220,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 16,
              strokeCap: StrokeCap.round,
              backgroundColor: const Color(0xFFE1F5FE),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF0288D1)),
            ),
          ),
          // Inner Info
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.water_drop_rounded,
                size: 48,
                color: Color(0xFF0288D1),
              ),
              const SizedBox(height: 6),
              Text(
                '$currentMl ml',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF01579B),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Goal: $goalMl ml ($percentage%)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
