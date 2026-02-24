import 'package:flutter/material.dart';
import 'package:mohas/screens/enterprise_detail_screen.dart';
import 'package:mohas/screens/enterprise_registration_form.dart';
import '../models/enterprise.dart';
import '../models/coach_model.dart';
import '../services/enterprise_service.dart';
import '../services/coach_service.dart';
import '../theme/app_theme.dart';
import '../widgets/enterprise_card.dart';

class EnterprisesScreen extends StatefulWidget {
  final CoachModel? coach; // null for supervisor
  final bool isSupervisor;

  const EnterprisesScreen({
    super.key,
    this.coach,
    required this.isSupervisor,
  });

  @override
  State<EnterprisesScreen> createState() => _EnterprisesScreenState();
}

class _EnterprisesScreenState extends State<EnterprisesScreen> {
  final EnterpriseService _enterpriseService = EnterpriseService();
  final CoachService _coachService = CoachService();
  String _searchQuery = '';
  String _selectedFilter = 'All';
  final List<String> _filters = [
    'All',
    'Active',
    'Graduated',
    'Needs Attention'
  ];

  Future<void> _showReassignDialog(Enterprise enterprise) async {
    final coaches = await _coachService.getActiveCoaches().first;
    CoachModel? selectedCoach;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reassign Enterprise'),
        content: StatefulBuilder(
          builder: (context, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${enterprise.businessName} will be reassigned.'),
              const SizedBox(height: 16),
              DropdownButtonFormField<CoachModel>(
                hint: const Text('Select new coach'),
                items:
                    coaches.where((c) => c.id != enterprise.coachId).map((c) {
                  return DropdownMenuItem(
                    value: c,
                    child: Text(c.fullName),
                  );
                }).toList(),
                onChanged: (value) => setState(() => selectedCoach = value),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (selectedCoach != null) {
                try {
                  await _enterpriseService.updateEnterprise(enterprise.id, {
                    'coachId': selectedCoach!.id,
                  });
                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Enterprise reassigned'),
                        backgroundColor: AppTheme.successColor,
                      ),
                    );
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
                }
              }
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.white,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                    decoration: const InputDecoration(
                      hintText: 'Search enterprises...',
                      prefixIcon: Icon(Icons.search),
                      border: InputBorder.none,
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _filters.map((filter) {
                      final isSelected = _selectedFilter == filter;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(filter),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _selectedFilter = filter;
                            });
                          },
                          backgroundColor: Colors.grey.shade50,
                          selectedColor: AppTheme.primaryColor.withOpacity(0.1),
                          checkmarkColor: AppTheme.primaryColor,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? AppTheme.primaryColor
                                : AppTheme.textSecondary,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Enterprise>>(
              stream: widget.isSupervisor
                  ? _enterpriseService.getAllEnterprises()
                  : _enterpriseService
                      .getEnterprisesForCoach(widget.coach!.id!),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final enterprises = snapshot.data ?? [];

                final filtered = enterprises.where((e) {
                  final matchesSearch = e.businessName
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase()) ||
                      e.ownerName
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase());
                  if (_selectedFilter == 'All') return matchesSearch;
                  if (_selectedFilter == 'Active')
                    return matchesSearch && e.status == 'Active';
                  if (_selectedFilter == 'Graduated')
                    return matchesSearch && e.status == 'Graduated';
                  if (_selectedFilter == 'Needs Attention') {
                    return matchesSearch && e.overallScore < 50;
                  }
                  return matchesSearch;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.business_outlined,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No enterprises found',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Try adjusting your search or filters',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: EnterpriseCard(
                        enterprise: filtered[index],
                        onTap: () {
                          if (widget.isSupervisor) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => EnterpriseDetailScreen(
                                  enterprise: filtered[index],
                                  coachId: filtered[index].coachId,
                                  canCreateEnterprises: true,
                                  isSupervisor: true,
                                ),
                              ),
                            );
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => EnterpriseDetailScreen(
                                  enterprise: filtered[index],
                                  coachId: widget.coach!.id!,
                                  canCreateEnterprises:
                                      widget.coach!.canCreateEnterprises,
                                  isSupervisor: false,
                                ),
                              ),
                            );
                          }
                        },
                        isSupervisor: widget.isSupervisor,
                        onReassign: _showReassignDialog,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: widget.isSupervisor
          ? null
          : (widget.coach != null && widget.coach!.canCreateEnterprises
              ? FloatingActionButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EnterpriseRegistrationForm(
                          coachId: widget.coach!.id!,
                          canCreateEnterprises:
                              widget.coach!.canCreateEnterprises,
                        ),
                      ),
                    );
                  },
                  backgroundColor: AppTheme.primaryColor,
                  child: const Icon(Icons.add),
                )
              : null),
    );
  }
}
