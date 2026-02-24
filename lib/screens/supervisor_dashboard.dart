import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/coach_service.dart';
import '../models/coach_model.dart';
import '../theme/app_theme.dart';
import 'register_coach_form.dart';
import 'coach_transfer_screen.dart';
import 'bulk_reassign_screen.dart';
import '../widgets/coach_detail_dialog.dart';

class SupervisorDashboard extends StatelessWidget {
  final String currentUserId;

  const SupervisorDashboard({super.key, required this.currentUserId});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Supervisor Dashboard'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.people), text: 'Coaches'),
              Tab(icon: Icon(Icons.bar_chart), text: 'Reports'),
              Tab(icon: Icon(Icons.settings), text: 'Settings'),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.person_add),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const RegisterCoachForm()),
                );
              },
            ),
          ],
        ),
        body: TabBarView(
          children: [
            // Coaches tab
            _buildCoachesTab(context),
            // Reports tab (placeholder)
            const Center(child: Text('Reports coming soon...')),
            // Settings tab (placeholder)
            const Center(child: Text('Settings coming soon...')),
          ],
        ),
      ),
    );
  }

  Widget _buildCoachesTab(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stats row with horizontal scrolling
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: _buildStatsRow(),
          ),
          const SizedBox(height: 24),
          // Coach replacement card
          _buildReplaceCoachCard(context),
          const SizedBox(height: 16),
          const Text(
            'All Coaches',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          // Coach list
          _buildCoachList(),
        ],
      ),
    );
  }

  Widget _buildReplaceCoachCard(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.swap_horiz, color: AppTheme.primaryColor),
        title: const Text('Replace Coach'),
        subtitle: const Text(
            'Transfer all enterprises and sessions to another coach'),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  CoachTransferScreen(supervisorId: currentUserId),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatsRow() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('coaches').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final coaches = snapshot.data!.docs;
        int total = coaches.length;
        int active = coaches.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data['accountStatus'] == 'Active';
        }).length;

        return Row(
          children: [
            _buildStatCard(
                'Total Coaches', total.toString(), Icons.people, Colors.blue),
            const SizedBox(width: 12),
            _buildStatCard('Active Coaches', active.toString(),
                Icons.check_circle, Colors.green),
            const SizedBox(width: 12),
            _buildStatCard('Avg Progress', '68%', Icons.trending_up,
                Colors.orange), // placeholder
          ],
        );
      },
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      width: 150, // fixed width to ensure horizontal scrolling works
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoachList() {
    return StreamBuilder<List<CoachModel>>(
      stream: CoachService().getCoaches(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final coaches = snapshot.data ?? [];
        if (coaches.isEmpty) {
          return const Center(child: Text('No coaches registered yet.'));
        }
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: coaches.length,
          itemBuilder: (context, index) {
            final coach = coaches[index];
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primaryColor,
                  child: Text(
                    coach.fullName.isNotEmpty
                        ? coach.fullName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                title: Text(coach.fullName),
                subtitle: Text(
                  '${coach.email} • ${coach.role} • ${coach.accountStatus} • '
                  'Create: ${coach.canCreateEnterprises ? "✅" : "❌"}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (coach.role != 'supervisor')
                      IconButton(
                        icon: const Icon(Icons.compare_arrows,
                            color: AppTheme.primaryColor),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => BulkReassignScreen(
                                sourceCoachId: coach.id!,
                                sourceCoachName: coach.fullName,
                              ),
                            ),
                          );
                        },
                      ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) => CoachDetailDialog(coach: coach),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
