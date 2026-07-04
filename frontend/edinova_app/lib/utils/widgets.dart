/// widgets.dart
/// ------------
/// Shared reusable widgets used across all screens.

import 'package:flutter/material.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'app_theme.dart';

// ---------------------------------------------------------------------------
// Score Circle
// ---------------------------------------------------------------------------
class ScoreCircle extends StatelessWidget {
  final double percent;   // 0.0 – 1.0
  final String label;
  final double radius;

  const ScoreCircle({
    super.key,
    required this.percent,
    required this.label,
    this.radius = 60,
  });

  Color get _color {
    if (percent >= 0.75) return AppTheme.accent;
    if (percent >= 0.50) return AppTheme.warning;
    return AppTheme.danger;
  }

  @override
  Widget build(BuildContext context) {
    return CircularPercentIndicator(
      radius: radius,
      lineWidth: 10,
      percent: percent.clamp(0.0, 1.0),
      center: Text(
        '${(percent * 100).toStringAsFixed(0)}%',
        style: const TextStyle(
          color: AppTheme.textPrimary,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
      footer: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          label,
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
        ),
      ),
      progressColor: _color,
      backgroundColor: AppTheme.card,
      circularStrokeCap: CircularStrokeCap.round,
      animation: true,
      animationDuration: 800,
    );
  }
}

// ---------------------------------------------------------------------------
// Skill Chip
// ---------------------------------------------------------------------------
class SkillChip extends StatelessWidget {
  final String label;
  final Color? color;

  const SkillChip({super.key, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final bg = (color ?? AppTheme.primary).withOpacity(0.15);
    final fg = color ?? AppTheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fg.withOpacity(0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Section Header
// ---------------------------------------------------------------------------
class SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;

  const SectionHeader({super.key, required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.primary.withOpacity(0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppTheme.primary, size: 20),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Info Card
// ---------------------------------------------------------------------------
class InfoCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color? iconColor;

  const InfoCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: (iconColor ?? AppTheme.primary).withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor ?? AppTheme.primary, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Loading Overlay
// ---------------------------------------------------------------------------
class LoadingOverlay extends StatelessWidget {
  final String message;

  const LoadingOverlay({super.key, this.message = 'Analysing...'});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: AppTheme.primary),
                const SizedBox(height: 20),
                Text(
                  message,
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Linear Score Bar
// ---------------------------------------------------------------------------
class ScoreBar extends StatelessWidget {
  final String label;
  final double percent;   // 0.0 – 1.0
  final Color? color;

  const ScoreBar({
    super.key,
    required this.label,
    required this.percent,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final barColor = color ?? (percent >= 0.7 ? AppTheme.accent : percent >= 0.4 ? AppTheme.warning : AppTheme.danger);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
              Text(
                '${(percent * 100).toStringAsFixed(0)}%',
                style: TextStyle(color: barColor, fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearPercentIndicator(
            lineHeight: 8,
            percent: percent.clamp(0.0, 1.0),
            progressColor: barColor,
            backgroundColor: AppTheme.card,
            barRadius: const Radius.circular(4),
            padding: EdgeInsets.zero,
            animation: true,
            animationDuration: 700,
          ),
        ],
      ),
    );
  }
}
