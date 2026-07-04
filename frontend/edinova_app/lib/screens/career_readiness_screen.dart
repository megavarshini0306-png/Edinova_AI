/// career_readiness_screen.dart
/// ----------------------------
/// Displays an overall career readiness score with breakdown,
/// strengths, and areas for improvement.

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/app_theme.dart';
import '../utils/widgets.dart';

class CareerReadinessScreen extends StatefulWidget {
  final List<String> skills;
  final int resumeScore;
  final String recommendedRole;
  final double matchPercentage;

  const CareerReadinessScreen({
    super.key,
    required this.skills,
    required this.resumeScore,
    required this.recommendedRole,
    required this.matchPercentage,
  });

  @override
  State<CareerReadinessScreen> createState() => _CareerReadinessScreenState();
}

class _CareerReadinessScreenState extends State<CareerReadinessScreen> {
  Map<String, dynamic>? _result;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadScore();
  }

  Future<void> _loadScore() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await ApiService.getCareerReadiness(
        skills: widget.skills,
        resumeScore: widget.resumeScore,
        recommendedRole: widget.recommendedRole,
        matchPercentage: widget.matchPercentage,
      );
      setState(() {
        _result = result;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Career Readiness'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadScore,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary))
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.wifi_off,
                            color: AppTheme.danger, size: 48),
                        const SizedBox(height: 16),
                        Text(_error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: AppTheme.textSecondary)),
                        const SizedBox(height: 16),
                        ElevatedButton(
                            onPressed: _loadScore,
                            child: const Text('Retry')),
                      ],
                    ),
                  ),
                )
              : _buildResults(),
    );
  }

  Widget _buildResults() {
    final overall = (_result!['overall_score'] as num?)?.toDouble() ?? 0;
    final level = _result!['readiness_level'] ?? '';
    final breakdown =
        _result!['breakdown'] as Map<String, dynamic>? ?? {};
    final strengths = List<String>.from(_result!['strengths'] ?? []);
    final improvements = List<String>.from(_result!['improvements'] ?? []);

    Color levelColor;
    if (level == 'Job Ready') {
      levelColor = AppTheme.accent;
    } else if (level == 'Nearly Ready') {
      levelColor = AppTheme.warning;
    } else {
      levelColor = AppTheme.danger;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---- Hero score ----
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  levelColor.withOpacity(0.3),
                  levelColor.withOpacity(0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: levelColor.withOpacity(0.3)),
            ),
            child: Column(
              children: [
                ScoreCircle(percent: overall / 100, label: '', radius: 70),
                const SizedBox(height: 14),
                Text(
                  level,
                  style: TextStyle(
                    color: levelColor,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.recommendedRole.isNotEmpty
                      ? 'For ${widget.recommendedRole}'
                      : 'Overall Assessment',
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // ---- Score breakdown ----
          const SectionHeader(
            title: 'Score Breakdown',
            icon: Icons.bar_chart,
          ),
          const SizedBox(height: 16),

          ScoreBar(
            label: 'Skill Diversity',
            percent: (breakdown['skill_diversity_score'] as num? ?? 0) / 100,
          ),
          ScoreBar(
            label: 'Resume Quality',
            percent: (breakdown['resume_quality_score'] as num? ?? 0) / 100,
          ),
          ScoreBar(
            label: 'Job Alignment',
            percent: (breakdown['job_alignment_score'] as num? ?? 0) / 100,
          ),
          const SizedBox(height: 28),

          // ---- Strengths ----
          const SectionHeader(
            title: 'Your Strengths',
            icon: Icons.thumb_up_outlined,
          ),
          const SizedBox(height: 12),
          strengths.isEmpty
              ? const Text('Keep building your profile!',
                  style: TextStyle(color: AppTheme.textSecondary))
              : Column(
                  children: strengths
                      .map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppTheme.accent.withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.check,
                                    color: AppTheme.accent, size: 16),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  s,
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
          const SizedBox(height: 24),

          // ---- Improvements ----
          const SectionHeader(
            title: 'Areas to Improve',
            icon: Icons.trending_up,
          ),
          const SizedBox(height: 12),
          improvements.isEmpty
              ? const Text('Excellent! You are well-prepared.',
                  style: TextStyle(color: AppTheme.accent))
              : Column(
                  children: improvements
                      .map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppTheme.warning.withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.arrow_upward,
                                    color: AppTheme.warning, size: 16),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  s,
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
          const SizedBox(height: 30),

          // ---- Input summary ----
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Analysis Input',
                    style: TextStyle(
                        color: AppTheme.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  _InputRow(label: 'Skills Detected', value: '${widget.skills.length}'),
                  _InputRow(label: 'Resume Score', value: '${widget.resumeScore}%'),
                  _InputRow(label: 'Top Role', value: widget.recommendedRole.isNotEmpty ? widget.recommendedRole : 'N/A'),
                  _InputRow(label: 'Role Match', value: '${widget.matchPercentage.toStringAsFixed(1)}%'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _InputRow extends StatelessWidget {
  final String label;
  final String value;

  const _InputRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 13)),
          Text(value,
              style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
