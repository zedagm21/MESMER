import 'package:flutter/material.dart';
import '../models/assessment.dart';
import '../services/assessment_service.dart';
import '../theme/app_theme.dart';
import 'baseline_diagnosis_form.dart';

class AssessmentDetailScreen extends StatelessWidget {
  final Assessment assessment;
  final String coachId;
  final String coachName;
  final bool canEdit; // based on permissions

  const AssessmentDetailScreen({
    super.key,
    required this.assessment,
    required this.coachId,
    required this.coachName,
    required this.canEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Assessment: ${assessment.enterpriseName}'),
        actions: [
          if (canEdit)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BaselineDiagnosisForm(
                      coachId: coachId,
                      coachName: coachName,
                      enterpriseId: assessment.enterpriseId,
                      enterpriseName: assessment.enterpriseName,
                      existingAssessment: assessment,
                    ),
                  ),
                );
              },
            ),
          // Delete for supervisors or coach? We'll allow only supervisors for now.
          // You can add logic based on role.
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSection('Assessment Info', [
              _buildInfoRow('Enterprise', assessment.enterpriseName),
              _buildInfoRow('Date',
                  '${assessment.date.day}/${assessment.date.month}/${assessment.date.year}'),
              _buildInfoRow('Type', assessment.type),
              _buildInfoRow('Status', assessment.status),
            ]),
            const SizedBox(height: 16),
            _buildSection('Scores', [
              ...assessment.scores.entries
                  .map((e) => _buildInfoRow(e.key, '${e.value}%')),
            ]),
            if (assessment.strengths.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildSection('Strengths',
                  assessment.strengths.map((s) => Text('• $s')).toList()),
            ],
            if (assessment.weaknesses.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildSection('Weaknesses',
                  assessment.weaknesses.map((w) => Text('• $w')).toList()),
            ],
            if (assessment.recommendations.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildSection('Recommendations',
                  assessment.recommendations.map((r) => Text('• $r')).toList()),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                  fontWeight: FontWeight.w500, color: AppTheme.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: color ?? AppTheme.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
