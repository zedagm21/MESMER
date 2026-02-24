import 'package:flutter/material.dart';
import '../services/coach_service.dart';
import '../services/enterprise_service.dart';
import '../services/session_service.dart';
import '../models/coach_model.dart';
import '../theme/app_theme.dart';

class CoachTransferScreen extends StatefulWidget {
  final String supervisorId;

  const CoachTransferScreen({super.key, required this.supervisorId});

  @override
  State<CoachTransferScreen> createState() => _CoachTransferScreenState();
}

class _CoachTransferScreenState extends State<CoachTransferScreen> {
  final CoachService _coachService = CoachService();
  final EnterpriseService _enterpriseService = EnterpriseService();
  final SessionService _sessionService = SessionService();

  CoachModel? _sourceCoach;
  CoachModel? _destinationCoach;
  List<CoachModel> _allActiveCoaches = [];
  bool _isLoading = false;
  int _enterpriseCount = 0;
  int _sessionCount = 0;

  @override
  void initState() {
    super.initState();
    _loadAllActiveCoaches();
  }

  Future<void> _loadAllActiveCoaches() async {
    final coaches = await _coachService.getActiveCoaches().first;
    setState(() {
      _allActiveCoaches = coaches;
    });
  }

  void _selectSourceCoach(CoachModel? coach) {
    setState(() {
      _sourceCoach = coach;
      // Clear destination when source changes
      _destinationCoach = null;
    });
    if (coach != null) {
      _countAffectedItems();
    }
  }

  Future<void> _countAffectedItems() async {
    if (_sourceCoach == null) return;
    final enterprises = await _enterpriseService
        .getEnterprisesForCoach(_sourceCoach!.id!)
        .first;
    final sessions = await _sessionService
        .getUpcomingSessionsForCoach(_sourceCoach!.id!)
        .first;
    setState(() {
      _enterpriseCount = enterprises.length;
      _sessionCount = sessions.length;
    });
  }

  Future<void> _executeTransfer() async {
    if (_sourceCoach == null || _destinationCoach == null) return;

    setState(() => _isLoading = true);

    try {
      await _enterpriseService.batchUpdateEnterprises(
        sourceCoachId: _sourceCoach!.id!,
        destCoachId: _destinationCoach!.id!,
      );

      await _sessionService.batchUpdateSessions(
        sourceCoachId: _sourceCoach!.id!,
        destCoachId: _destinationCoach!.id!,
      );

      await _coachService.deactivateCoach(_sourceCoach!.id!);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Coach replaced successfully!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Destination dropdown items: all active coaches except the source
    final destItems = _sourceCoach == null
        ? <CoachModel>[]
        : _allActiveCoaches.where((c) => c.id != _sourceCoach!.id).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Replace Coach')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Step 1: Select source coach',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<CoachModel>(
                    initialValue: _sourceCoach,
                    hint: const Text('Choose coach to replace'),
                    items: _allActiveCoaches.map((c) {
                      return DropdownMenuItem(
                        value: c,
                        child: Text(c.fullName),
                      );
                    }).toList(),
                    onChanged: _selectSourceCoach,
                  ),
                  const SizedBox(height: 24),
                  if (_sourceCoach != null) ...[
                    const Text('Step 2: Select destination coach',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<CoachModel>(
                      initialValue: _destinationCoach,
                      hint: const Text('Choose new coach'),
                      items: destItems.map((c) {
                        return DropdownMenuItem(
                          value: c,
                          child: Text(c.fullName),
                        );
                      }).toList(),
                      onChanged: (value) =>
                          setState(() => _destinationCoach = value),
                    ),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Summary',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            Text('Enterprises to transfer: $_enterpriseCount'),
                            Text(
                                'Upcoming sessions to transfer: $_sessionCount'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed:
                          _sourceCoach != null && _destinationCoach != null
                              ? _executeTransfer
                              : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      child: const Text('Transfer and Deactivate'),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
