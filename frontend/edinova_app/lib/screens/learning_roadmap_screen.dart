/// learning_roadmap_screen.dart
/// ----------------------------
/// Personalized learning roadmap generated from missing skills.
/// Topics are prioritized and resources are provided for each skill.

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/app_theme.dart';
import '../utils/widgets.dart';

class LearningRoadmapScreen extends StatefulWidget {
  final List<String> missingSkills;

  const LearningRoadmapScreen({super.key, required this.missingSkills});

  @override
  State<LearningRoadmapScreen> createState() => _LearningRoadmapScreenState();
}

class _LearningRoadmapScreenState extends State<LearningRoadmapScreen> {
  List<dynamic> _roadmap = [];
  bool _isLoading = true;
  String? _error;
  String? _message;

  @override
  void initState() {
    super.initState();
    _loadRoadmap();
  }

  Future<void> _loadRoadmap() async {
    // If no missing skills provided, ask user to enter skills manually
    if (widget.missingSkills.isEmpty) {
      setState(() {
        _isLoading = false;
        _message = 'No missing skills provided. Navigate here via Skill Gap Analysis.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await ApiService.getLearningRoadmap(widget.missingSkills);
      setState(() {
        _roadmap = result['roadmap'] ?? [];
        _message = result['message'];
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
      appBar: AppBar(title: const Text('Learning Roadmap')),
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
                        const Icon(Icons.error_outline,
                            color: AppTheme.danger, size: 48),
                        const SizedBox(height: 16),
                        Text(_error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: AppTheme.textSecondary)),
                      ],
                    ),
                  ),
                )
              : _message != null && _roadmap.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_circle,
                                color: AppTheme.accent, size: 64),
                            const SizedBox(height: 20),
                            Text(
                              _message!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        const SectionHeader(
                          title: 'Your Learning Plan',
                          icon: Icons.map_outlined,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${_roadmap.length} skills to master — sorted by priority',
                          style: const TextStyle(
                              color: AppTheme.textSecondary, fontSize: 13),
                        ),
                        const SizedBox(height: 20),
                        ..._roadmap.asMap().entries.map(
                              (e) => _RoadmapCard(
                                  step: e.key + 1, data: e.value),
                            ),
                      ],
                    ),
    );
  }
}

// ---------------------------------------------------------------------------
// Roadmap Card
// ---------------------------------------------------------------------------
class _RoadmapCard extends StatelessWidget {
  final int step;
  final Map<String, dynamic> data;

  const _RoadmapCard({required this.step, required this.data});

  Color get _priorityColor {
    final p = data['priority'] as int? ?? 3;
    if (p == 1) return AppTheme.danger;
    if (p == 2) return AppTheme.warning;
    return AppTheme.accent;
  }

  String get _priorityLabel {
    final p = data['priority'] as int? ?? 3;
    if (p == 1) return 'HIGH';
    if (p == 2) return 'MEDIUM';
    return 'LOW';
  }

  @override
  Widget build(BuildContext context) {
    final topics = List<String>.from(data['topics'] ?? []);
    final resources = List<String>.from(data['recommended_resources'] ?? []);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Step line
            Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _priorityColor.withOpacity(0.2),
                    shape: BoxShape.circle,
                    border: Border.all(color: _priorityColor),
                  ),
                  child: Center(
                    child: Text(
                      '$step',
                      style: TextStyle(
                          color: _priorityColor,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: _priorityColor.withOpacity(0.2),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),

            // Card body
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              data['skill'] ?? '',
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _priorityColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _priorityLabel,
                              style: TextStyle(
                                color: _priorityColor,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Duration
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.access_time,
                              size: 14, color: AppTheme.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            data['estimated_duration'] ?? '',
                            style: const TextStyle(
                                color: AppTheme.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),

                      // Topics
                      if (topics.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'Topics to cover:',
                          style: TextStyle(
                              color: AppTheme.textSecondary, fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        ...topics.map(
                          (t) => Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Row(
                              children: [
                                Icon(Icons.circle,
                                    size: 6, color: _priorityColor),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    t,
                                    style: const TextStyle(
                                        color: AppTheme.textPrimary,
                                        fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],

                      // Resources
                      if (resources.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'Recommended resources:',
                          style: TextStyle(
                              color: AppTheme.textSecondary, fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: resources
                              .map((r) => SkillChip(
                                    label: r,
                                    color: AppTheme.secondary,
                                  ))
                              .toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
