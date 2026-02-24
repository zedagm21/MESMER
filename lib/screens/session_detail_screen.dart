import 'package:flutter/material.dart';
import '../services/session_service.dart';
import '../models/session.dart';
import '../models/enterprise.dart';
import '../theme/app_theme.dart';
import 'coaching_session_form.dart';

class SessionDetailScreen extends StatefulWidget {
  final CoachingSession session;

  const SessionDetailScreen({super.key, required this.session});

  @override
  State<SessionDetailScreen> createState() => _SessionDetailScreenState();
}

class _SessionDetailScreenState extends State<SessionDetailScreen> {
  final SessionService _sessionService = SessionService();
  bool _isLoading = false;

  Future<void> _markAsCompleted() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as Completed'),
        content: const Text(
            'Are you sure you want to mark this session as completed?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Complete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      await _sessionService.markSessionAsCompleted(widget.session.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Session marked as completed'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.pop(context); // Go back to sessions list
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error: $e'), backgroundColor: AppTheme.errorColor),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteSession() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Session'),
        content: const Text(
            'Are you sure? This will hide the session from all views.'),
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

    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      await _sessionService.softDeleteSession(widget.session.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Session deleted'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.pop(context); // Go back to sessions list
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error: $e'), backgroundColor: AppTheme.errorColor),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _editSession() {
    final enterprise = Enterprise(
      id: widget.session.enterpriseId,
      coachId: widget.session.coachId,
      businessName: widget.session.enterpriseName,
      ownerName: '',
      sector: '',
      location: '',
      phone: '',
      status: '',
      registrationDate: DateTime.now(),
      scores: {},
      priorities: [],
      imageUrl: null,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CoachingSessionForm(
          coachId: widget.session.coachId,
          coachName: widget.session.coachName,
          preSelectedEnterprise: enterprise,
          existingSession: widget.session,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final isCompleted = session.actualDate != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Session Details'),
        actions: [
          if (!isCompleted)
            IconButton(
              icon: const Icon(Icons.check_circle_outline),
              onPressed: _isLoading ? null : _markAsCompleted,
            ),
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: _editSession,
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _deleteSession,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInfoRow('Enterprise', session.enterpriseName),
                          _buildInfoRow('Coach', session.coachName),
                          _buildInfoRow(
                            'Scheduled Date',
                            '${session.scheduledDate.day}/${session.scheduledDate.month}/${session.scheduledDate.year}',
                          ),
                          if (isCompleted)
                            _buildInfoRow(
                              'Completed Date',
                              '${session.actualDate!.day}/${session.actualDate!.month}/${session.actualDate!.year}',
                            ),
                          _buildInfoRow('Visit Type', session.type),
                          _buildInfoRow('Status', session.status,
                              color: isCompleted
                                  ? AppTheme.successColor
                                  : AppTheme.warningColor),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Notes',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text(session.notes),
                        ],
                      ),
                    ),
                  ),
                  if (session.actionItems.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Action Items',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            ...session.actionItems.map((item) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      item['completed'] == true
                                          ? Icons.check_circle
                                          : Icons.radio_button_unchecked,
                                      size: 20,
                                      color: item['completed'] == true
                                          ? AppTheme.successColor
                                          : Colors.grey,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(item['description']),
                                          if (item['dueDate'] != null)
                                            Text(
                                              'Due: ${item['dueDate'].day}/${item['dueDate'].month}/${item['dueDate'].year}',
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (session.evidenceUrls.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Evidence',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: session.evidenceUrls.map((url) {
                                return GestureDetector(
                                  onTap: () {
                                    // TODO: Show image fullscreen or open document
                                  },
                                  child: Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      image:
                                          url.toLowerCase().endsWith('.jpg') ||
                                                  url
                                                      .toLowerCase()
                                                      .endsWith('.png') ||
                                                  url
                                                      .toLowerCase()
                                                      .endsWith('.jpeg')
                                              ? DecorationImage(
                                                  image: NetworkImage(url),
                                                  fit: BoxFit.cover,
                                                )
                                              : null,
                                      color: Colors.grey[200],
                                    ),
                                    child: !(url
                                                .toLowerCase()
                                                .endsWith('.jpg') ||
                                            url
                                                .toLowerCase()
                                                .endsWith('.png') ||
                                            url.toLowerCase().endsWith('.jpeg'))
                                        ? const Icon(Icons.insert_drive_file,
                                            size: 40)
                                        : null,
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (session.nextSessionDate != null) ...[
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Next Session',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            Text(
                              'Scheduled: ${session.nextSessionDate!.day}/${session.nextSessionDate!.month}/${session.nextSessionDate!.year}',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
              width: 120,
              child: Text('$label:',
                  style: const TextStyle(fontWeight: FontWeight.w500))),
          Expanded(child: Text(value, style: TextStyle(color: color))),
        ],
      ),
    );
  }
}
