import 'package:flutter/material.dart';
import '../models/coach_model.dart';
import '../services/coach_service.dart';
import '../theme/app_theme.dart';

class CoachDetailDialog extends StatefulWidget {
  final CoachModel coach;

  const CoachDetailDialog({super.key, required this.coach});

  @override
  State<CoachDetailDialog> createState() => _CoachDetailDialogState();
}

class _CoachDetailDialogState extends State<CoachDetailDialog> {
  late bool _canCreateEnterprises;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _canCreateEnterprises = widget.coach.canCreateEnterprises;
  }

  Future<void> _updatePermission() async {
    setState(() => _isUpdating = true);
    try {
      await CoachService().updateCoach(widget.coach.id!, {
        'canCreateEnterprises': _canCreateEnterprises,
      });
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Permission updated'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error: $e'), backgroundColor: AppTheme.errorColor),
        );
      }
    } finally {
      setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.coach.fullName),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Email: ${widget.coach.email}'),
          Text('Phone: ${widget.coach.phone}'),
          Text('Status: ${widget.coach.accountStatus}'),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text('Can create enterprises:'),
              const Spacer(),
              Switch(
                value: _canCreateEnterprises,
                onChanged: (value) {
                  setState(() {
                    _canCreateEnterprises = value;
                  });
                },
                activeThumbColor: AppTheme.primaryColor,
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isUpdating ? null : _updatePermission,
          child: _isUpdating
              ? const SizedBox(
                  width: 16, height: 16, child: CircularProgressIndicator())
              : const Text('Save'),
        ),
      ],
    );
  }
}
