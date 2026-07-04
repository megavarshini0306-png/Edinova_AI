/// dashboard_screen.dart
/// ---------------------
/// Main dashboard showing summary of all analysis results.
/// Acts as the home screen after resume upload is complete.

import 'package:flutter/material.dart';
import '../utils/app_theme.dart';
import '../utils/widgets.dart';
import 'resume_screen.dart';
import 'job_recommendation_screen.dart';
import 'skill_gap_screen.dart';
import 'learning_roadmap_screen.dart';
import 'interview_screen.dart';
import 'fake_job_screen.dart';
import 'career_readiness_screen.dart';

class DashboardScreen extends StatelessWidget {
  /// Shared state passed from resume upload through all screens
  final List<String> skills;
  final int resumeScore;
  final String topRole;
  final double confidence;

  const DashboardScreen({
    super.key,
    required this.skills,
    required this.resumeScore,
    required this.topRole,
    required this.confidence,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: CustomScrollView(
        slivers: [
          // ---- App Bar ----
          SliverAppBar(
            expandedHeight: 160,
            pinned: true,
            backgroundColor: AppTheme.surface,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.primary, Color(0xFF7C3AED)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          '👋 Welcome to Edinova AI',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Your Career Dashboard',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ---- Score cards row ----
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.description_outlined,
                        label: 'Resume Score',
                        value: '$resumeScore%',
                        color: resumeScore >= 70
                            ? AppTheme.accent
                            : resumeScore >= 40
                                ? AppTheme.warning
                                : AppTheme.danger,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.work_outline,
                        label: 'Top Match',
                        value: confidence > 0
                            ? '${confidence.toStringAsFixed(0)}%'
                            : 'N/A',
                        color: AppTheme.secondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.code,
                        label: 'Skills Found',
                        value: '${skills.length}',
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // ---- Recommended role ----
                if (topRole.isNotEmpty)
                  InfoCard(
                    title: 'Top Career Recommendation',
                    value: topRole,
                    icon: Icons.star_outline,
                    iconColor: AppTheme.warning,
                  ),
                const SizedBox(height: 20),

                // ---- Detected skills ----
                const SectionHeader(
                    title: 'Detected Skills', icon: Icons.lightbulb_outlined),
                const SizedBox(height: 12),
                skills.isEmpty
                    ? const Text(
                        'No skills detected. Upload your resume first.',
                        style:
                            TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                      )
                    : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: skills
                            .map((s) => SkillChip(label: s))
                            .toList(),
                      ),
                const SizedBox(height: 28),

                // ---- Feature navigation grid ----
                const SectionHeader(
                    title: 'AI Features', icon: Icons.grid_view_rounded),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1.2,
                  children: [
                    _FeatureTile(
                      icon: Icons.work_outline,
                      label: 'Job\nRecommendation',
                      color: AppTheme.primary,
                      onTap: () => _navigate(
                        context,
                        JobRecommendationScreen(skills: skills),
                      ),
                    ),
                    _FeatureTile(
                      icon: Icons.analytics_outlined,
                      label: 'Skill Gap\nAnalysis',
                      color: AppTheme.secondary,
                      onTap: () => _navigate(
                        context,
                        SkillGapScreen(skills: skills, defaultRole: topRole),
                      ),
                    ),
                    _FeatureTile(
                      icon: Icons.map_outlined,
                      label: 'Learning\nRoadmap',
                      color: AppTheme.accent,
                      onTap: () => _navigate(
                        context,
                        const LearningRoadmapScreen(missingSkills: []),
                      ),
                    ),
                    _FeatureTile(
                      icon: Icons.question_answer_outlined,
                      label: 'Interview\nPrep',
                      color: AppTheme.warning,
                      onTap: () => _navigate(
                        context,
                        InterviewScreen(defaultRole: topRole),
                      ),
                    ),
                    _FeatureTile(
                      icon: Icons.security,
                      label: 'Fake Job\nDetector',
                      color: AppTheme.danger,
                      onTap: () => _navigate(
                        context,
                        const FakeJobScreen(),
                      ),
                    ),
                    _FeatureTile(
                      icon: Icons.military_tech_outlined,
                      label: 'Career\nReadiness',
                      color: const Color(0xFF8B5CF6),
                      onTap: () => _navigate(
                        context,
                        CareerReadinessScreen(
                          skills: skills,
                          resumeScore: resumeScore,
                          recommendedRole: topRole,
                          matchPercentage: confidence,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
              ]),
            ),
          ),
        ],
      ),
      // ---- FAB: upload new resume ----
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ResumeScreen()),
        ),
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.upload_file),
        label: const Text('New Resume'),
      ),
    );
  }

  void _navigate(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }
}

// ---------------------------------------------------------------------------
// Internal: small stat card
// ---------------------------------------------------------------------------
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 11)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Internal: feature navigation tile
// ---------------------------------------------------------------------------
class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _FeatureTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
