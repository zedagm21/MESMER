import 'package:flutter/material.dart';
import '../models/enterprise.dart';
import '../services/enterprise_service.dart';
import '../theme/app_theme.dart';
import 'enterprise_registration_form.dart';

class EnterpriseDetailScreen extends StatelessWidget {
  final Enterprise enterprise;
  final String coachId;
  final bool canCreateEnterprises; // for permission when editing
  final bool isSupervisor; // to control edit/delete visibility

  const EnterpriseDetailScreen({
    super.key,
    required this.enterprise,
    required this.coachId,
    required this.canCreateEnterprises,
    required this.isSupervisor,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(enterprise.businessName),
        actions: [
          if (isSupervisor || canCreateEnterprises)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EnterpriseRegistrationForm(
                      coachId: coachId,
                      canCreateEnterprises: canCreateEnterprises,
                      existingEnterprise: enterprise,
                    ),
                  ),
                );
              },
            ),
          if (isSupervisor) // only supervisors can delete
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Delete Enterprise'),
                    content: const Text(
                        'Are you sure? This will hide the enterprise from all views.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  try {
                    await EnterpriseService()
                        .softDeleteEnterprise(enterprise.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Enterprise deleted'),
                          backgroundColor: AppTheme.successColor,
                        ),
                      );
                      Navigator.pop(context);
                    }
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: $e'),
                        backgroundColor: AppTheme.errorColor,
                      ),
                    );
                  }
                }
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSection('Business Information', [
              _buildInfoRow('Business Name', enterprise.businessName),
              _buildInfoRow('Owner', enterprise.ownerName),
              _buildInfoRow('Sector', enterprise.sector),
              _buildInfoRow('Location', enterprise.location),
              _buildInfoRow('Phone', enterprise.phone),
              _buildInfoRow('Status', enterprise.status),
              _buildInfoRow('Registration Date',
                  '${enterprise.registrationDate.day}/${enterprise.registrationDate.month}/${enterprise.registrationDate.year}'),
            ]),
            const SizedBox(height: 16),
            _buildSection('Scores', [
              _buildInfoRow('Finance', '${enterprise.financeScore}%'),
              _buildInfoRow('Marketing', '${enterprise.marketingScore}%'),
              _buildInfoRow('Operations', '${enterprise.operationsScore}%'),
              _buildInfoRow('HR', '${enterprise.hrScore}%'),
              _buildInfoRow('Governance', '${enterprise.governanceScore}%'),
              _buildInfoRow(
                  'Overall', '${enterprise.overallScore.toStringAsFixed(1)}%',
                  color: AppColors.getScoreColor(enterprise.overallScore)),
            ]),
            const SizedBox(height: 16),
            _buildSection('Priorities', [
              ...enterprise.priorities.map((p) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.warning,
                            size: 16, color: AppTheme.warningColor),
                        const SizedBox(width: 8),
                        Expanded(child: Text(p)),
                      ],
                    ),
                  )),
            ]),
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
