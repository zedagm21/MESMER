import 'package:flutter/material.dart';
import '../services/enterprise_service.dart';
import '../services/coach_service.dart';
import '../models/enterprise.dart';
import '../models/coach_model.dart';
import '../theme/app_theme.dart';

class BulkReassignScreen extends StatefulWidget {
  final String sourceCoachId;
  final String sourceCoachName;

  const BulkReassignScreen({
    super.key,
    required this.sourceCoachId,
    required this.sourceCoachName,
  });

  @override
  State<BulkReassignScreen> createState() => _BulkReassignScreenState();
}

class _BulkReassignScreenState extends State<BulkReassignScreen> {
  final EnterpriseService _enterpriseService = EnterpriseService();
  final CoachService _coachService = CoachService();

  Set<String> _selectedEnterpriseIds = {};
  CoachModel? _destinationCoach;
  List<CoachModel> _otherCoaches = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadOtherCoaches();
  }

  Future<void> _loadOtherCoaches() async {
    final allCoaches = await _coachService.getActiveCoaches().first;
    setState(() {
      _otherCoaches =
          allCoaches.where((c) => c.id != widget.sourceCoachId).toList();
    });
  }

  void _toggleSelection(String enterpriseId) {
    setState(() {
      if (_selectedEnterpriseIds.contains(enterpriseId)) {
        _selectedEnterpriseIds.remove(enterpriseId);
      } else {
        _selectedEnterpriseIds.add(enterpriseId);
      }
    });
  }

  void _selectAll(List<Enterprise> enterprises) {
    setState(() {
      if (_selectedEnterpriseIds.length == enterprises.length) {
        _selectedEnterpriseIds.clear();
      } else {
        _selectedEnterpriseIds = enterprises.map((e) => e.id).toSet();
      }
    });
  }

  Future<void> _reassignSelected() async {
    if (_destinationCoach == null || _selectedEnterpriseIds.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      await _enterpriseService.batchUpdateSelectedEnterprises(
        enterpriseIds: _selectedEnterpriseIds.toList(),
        destCoachId: _destinationCoach!.id!,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '${_selectedEnterpriseIds.length} enterprises reassigned successfully'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error: $e'), backgroundColor: AppTheme.errorColor),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bulk Reassign Enterprises'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey.shade200, height: 1),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Source coach info
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.white,
                  child: Row(
                    children: [
                      const Icon(Icons.person, color: AppTheme.primaryColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Source Coach',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey)),
                            Text(widget.sourceCoachName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Destination coach dropdown
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: DropdownButtonFormField<CoachModel>(
                    initialValue: _destinationCoach,
                    hint: const Text('Select destination coach'),
                    items: _otherCoaches.map((c) {
                      return DropdownMenuItem(
                          value: c, child: Text(c.fullName));
                    }).toList(),
                    onChanged: (value) =>
                        setState(() => _destinationCoach = value),
                    decoration: const InputDecoration(
                      labelText: 'Destination Coach',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                // Enterprise list header with select all
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Enterprises from ${widget.sourceCoachName}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          // We need the enterprises list – we'll handle in StreamBuilder
                        },
                        child: Text(_selectedEnterpriseIds.isEmpty
                            ? 'Select All'
                            : 'Deselect All'),
                      ),
                    ],
                  ),
                ),
                // Enterprise list
                Expanded(
                  child: StreamBuilder<List<Enterprise>>(
                    stream: _enterpriseService
                        .getEnterprisesForCoach(widget.sourceCoachId),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(child: Text('Error: ${snapshot.error}'));
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final enterprises = snapshot.data!;
                      if (enterprises.isEmpty) {
                        return const Center(
                            child:
                                Text('No enterprises found for this coach.'));
                      }
                      return ListView.builder(
                        itemCount: enterprises.length,
                        itemBuilder: (context, index) {
                          final e = enterprises[index];
                          final isSelected =
                              _selectedEnterpriseIds.contains(e.id);
                          return CheckboxListTile(
                            title: Text(e.businessName),
                            subtitle: Text(e.ownerName),
                            value: isSelected,
                            onChanged: (_) => _toggleSelection(e.id),
                            secondary: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: e.overallScore < 50
                                    ? AppTheme.errorColor
                                    : e.overallScore < 70
                                        ? AppTheme.warningColor
                                        : AppTheme.successColor,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                // Bottom button
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.white,
                  child: SafeArea(
                    child: Column(
                      children: [
                        Text(
                          '${_selectedEnterpriseIds.length} enterprise(s) selected',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: (_destinationCoach != null &&
                                    _selectedEnterpriseIds.isNotEmpty)
                                ? _reassignSelected
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.successColor,
                              minimumSize: const Size(double.infinity, 50),
                            ),
                            child: const Text('Reassign Selected'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
