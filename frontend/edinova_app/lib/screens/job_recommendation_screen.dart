/// job_recommendation_screen.dart
/// --------------------------------
/// Displays AI-generated job recommendations using TF-IDF cosine similarity.

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/app_theme.dart';
import '../utils/widgets.dart';
import 'skill_gap_screen.dart';
import 'interview_screen.dart';

class JobRecommendationScreen extends StatefulWidget {
  final List<String> skills;

  const JobRecommendationScreen({super.key, required this.skills});

  @override
  State<JobRecommendationScreen> createState() =>
      _JobRecommendationScreenState();
}

class _JobRecommendationScreenState extends State<JobRecommendationScreen> {
  List<dynamic> _recommendations = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRecommendations();
  }

  Future<void> _loadRecommendations() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final result = await ApiService.recommendJobs(widget.skills);
      setState(() {
        _recommendations = result['recommendations'] ?? [];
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
        title: const Text('Job Recommendations'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadRecommendations,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary))
          : _error != null
              ? _ErrorView(message: _error!, onRetry: _loadRecommendations)
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const SectionHeader(
                      title: 'Best Matches for You',
                      icon: Icons.work_outline,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Based on ${widget.skills.length} skills detected in your resume',
                      style: const TextStyle(
                          color: AppTheme.textSecondary, fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    ..._recommendations.asMap().entries.map(
                          (entry) => _JobCard(
                            rank: entry.key + 1,
                            job: entry.value,
                          ),
                        ),
                  ],
                ),
    );
  }
}

// ---------------------------------------------------------------------------
// Job Card
// ---------------------------------------------------------------------------
class _JobCard extends StatelessWidget {
  final int rank;
  final Map<String, dynamic> job;

  const _JobCard({required this.rank, required this.job});

  @override
  Widget build(BuildContext context) {
    final confidence = (job['confidence'] as num?)?.toDouble() ?? 0.0;
    final companies = List<String>.from(job['companies'] ?? []);
    final skillsRequired = List<String>.from(job['skills_required'] ?? []);

    Color rankColor;
    if (rank == 1) {
      rankColor = AppTheme.warning;
    } else if (rank == 2) {
      rankColor = AppTheme.textSecondary;
    } else {
      rankColor = const Color(0xFFB45309);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: rankColor.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '#$rank',
                      style: TextStyle(
                        color: rankColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    job['role'] ?? '',
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                // Confidence badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: (confidence >= 60
                            ? AppTheme.accent
                            : confidence >= 30
                                ? AppTheme.warning
                                : AppTheme.danger)
                        .withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${confidence.toStringAsFixed(1)}%',
                    style: TextStyle(
                      color: confidence >= 60
                          ? AppTheme.accent
                          : confidence >= 30
                              ? AppTheme.warning
                              : AppTheme.danger,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Confidence bar
            ScoreBar(
              label: 'Confidence',
              percent: confidence / 100,
            ),

            // Description
            if (job['description'] != null &&
                job['description'].toString().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                job['description'],
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 13),
              ),
            ],

            // Companies
            if (companies.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Companies hiring:',
                style:
                    TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: companies
                    .map((c) => SkillChip(label: c, color: AppTheme.secondary))
                    .toList(),
              ),
            ],

            // Skills
            if (skillsRequired.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Required skills:',
                style:
                    TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: skillsRequired
                    .where((s) => s.trim().isNotEmpty)
                    .map((s) => SkillChip(
                          label: s,
                          color: AppTheme.primary,
                        ))
                    .toList(),
              ),
            ],

            const SizedBox(height: 16),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SkillGapScreen(
                          skills: [],
                          defaultRole: job['role'],
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.analytics_outlined, size: 16),
                    label: const Text('Skill Gap'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.secondary,
                      side: const BorderSide(color: AppTheme.secondary),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            InterviewScreen(defaultRole: job['role']),
                      ),
                    ),
                    icon: const Icon(Icons.help_outline, size: 16),
                    label: const Text('Prep Interview'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Error view
// ---------------------------------------------------------------------------
class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off, color: AppTheme.danger, size: 52),
            const SizedBox(height: 16),
            const Text(
              'Could not connect to backend',
              style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
