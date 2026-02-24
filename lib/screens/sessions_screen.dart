import 'package:flutter/material.dart';
import 'package:mohas/screens/coaching_session_form.dart';
import 'package:mohas/screens/session_detail_screen.dart';
import '../services/session_service.dart';
import '../services/enterprise_service.dart';
import '../models/session.dart';
import '../theme/app_theme.dart';
import '../widgets/session_card.dart';

class SessionsScreen extends StatefulWidget {
  final String coachId;
  final String coachName;

  const SessionsScreen({
    super.key,
    required this.coachId,
    required this.coachName,
  });

  @override
  State<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends State<SessionsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final SessionService _sessionService = SessionService();
  final EnterpriseService _enterpriseService = EnterpriseService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  Future<void> _createNewSession() async {
    final enterprises =
        await _enterpriseService.getEnterprisesForCoach(widget.coachId).first;
    if (enterprises.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('No enterprises found. Please add an enterprise first.')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Enterprise'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: enterprises.length,
            itemBuilder: (context, index) {
              final enterprise = enterprises[index];
              return ListTile(
                title: Text(enterprise.businessName),
                subtitle: Text(enterprise.ownerName),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CoachingSessionForm(
                        coachId: widget.coachId,
                        coachName: widget.coachName,
                        preSelectedEnterprise: enterprise,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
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
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: AppTheme.primaryColor,
              unselectedLabelColor: Colors.grey,
              indicatorColor: AppTheme.primaryColor,
              indicatorWeight: 3,
              tabs: const [
                Tab(text: 'Upcoming'),
                Tab(text: 'Completed'),
                Tab(text: 'Overdue'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildSessionsStream(
                  _sessionService.getUpcomingSessionsForCoach(widget.coachId),
                  tabName: 'Upcoming',
                ),
                _buildSessionsStream(
                  _sessionService.getCompletedSessionsForCoach(widget.coachId),
                  tabName: 'Completed',
                ),
                _buildSessionsStream(
                  _sessionService.getOverdueSessionsForCoach(widget.coachId),
                  tabName: 'Overdue',
                  isOverdue: true,
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createNewSession,
        backgroundColor: AppTheme.primaryColor,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSessionsStream(
    Stream<List<CoachingSession>> stream, {
    required String tabName,
    bool isOverdue = false,
  }) {
    return StreamBuilder<List<CoachingSession>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          print('Error in $tabName stream: ${snapshot.error}');
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final sessions = snapshot.data ?? [];
        // Log the received sessions for this tab
        print('$tabName tab received ${sessions.length} sessions');
        for (var s in sessions) {
          print(
              '  Session: ${s.id}, actualDate: ${s.actualDate}, scheduled: ${s.scheduledDate}');
        }

        if (sessions.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.event_busy,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  isOverdue ? 'No overdue sessions' : 'No sessions found',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: sessions.length,
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SessionCard(
                session: sessions[index],
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          SessionDetailScreen(session: sessions[index]),
                    ),
                  );
                },
                isOverdue: isOverdue,
              ),
            );
          },
        );
      },
    );
  }
}
