import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/services/database_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/glassmorphic_container.dart';
import '../../../dashboard/presentation/providers/announcements_provider.dart';
import '../../../requests/presentation/providers/requests_provider.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DatabaseService _dbService = DatabaseService();

  final _announcementTitleController = TextEditingController();
  final _announcementContentController = TextEditingController();
  String _selectedUrgency = 'normal';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _announcementTitleController.dispose();
    _announcementContentController.dispose();
    super.dispose();
  }

  Future<void> _submitAnnouncement() async {
    if (_announcementTitleController.text.isNotEmpty &&
        _announcementContentController.text.isNotEmpty) {
      final announceProvider = Provider.of<AnnouncementsProvider>(
        context,
        listen: false,
      );
      await announceProvider.postAnnouncement(
        title: _announcementTitleController.text,
        content: _announcementContentController.text,
        urgency: _selectedUrgency,
      );
      _announcementTitleController.clear();
      _announcementContentController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Emergency Announcement broadcasted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final requestsProvider = Provider.of<RequestsProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryRed,
          labelColor: AppTheme.primaryRed,
          unselectedLabelColor: isDark ? Colors.white70 : Colors.black54,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.analytics), text: 'Stats & Charts'),
            Tab(icon: Icon(Icons.people), text: 'Users'),
            Tab(icon: Icon(Icons.report), text: 'Requests'),
            Tab(icon: Icon(Icons.campaign), text: 'Announcements'),
          ],
        ),
      ),
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF140D12), const Color(0xFF0F0B0D)]
                    : [const Color(0xFFFFF1F1), const Color(0xFFFAFAFA)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          TabBarView(
            controller: _tabController,
            children: [
              // 1. STATS & CHARTS TAB
              _buildStatsTab(isDark),

              // 2. USERS MANAGEMENT TAB
              _buildUsersTab(),

              // 3. REQUESTS MODERATION TAB
              _buildRequestsTab(requestsProvider),

              // 4. ANNOUNCEMENTS BROADCAST TAB
              _buildAnnouncementsTab(isDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsTab(bool isDark) {
    return FutureBuilder<List<UserModel>>(
      future: _dbService.getAllUsers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final users = snapshot.data ?? [];
        final donorsCount = users.where((u) => u.role == 'donor').length;
        final regularUsersCount = users.where((u) => u.role == 'user').length;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'System Overview',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              // Numeric Stats Cards Grid
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.5,
                children: [
                  _buildStatMetricCard(
                    'Total Accounts',
                    '${users.length}',
                    Icons.group,
                    Colors.blue,
                  ),
                  _buildStatMetricCard(
                    'Active Donors',
                    '$donorsCount',
                    Icons.water_drop,
                    AppTheme.primaryRed,
                  ),
                  _buildStatMetricCard(
                    'Regular Users',
                    '$regularUsersCount',
                    Icons.person,
                    Colors.orange,
                  ),
                  _buildStatMetricCard(
                    'Verified Hosp.',
                    '2',
                    Icons.local_hospital,
                    Colors.green,
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // fl_chart Pie Chart for User Roles
              const Text(
                'User Role Distribution',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              GlassmorphicContainer(
                height: 250,
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 4,
                          centerSpaceRadius: 40,
                          sections: [
                            PieChartSectionData(
                              value: donorsCount.toDouble(),
                              title: 'Donors',
                              color: AppTheme.primaryRed,
                              radius: 50,
                              titleStyle: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                            PieChartSectionData(
                              value: regularUsersCount.toDouble(),
                              title: 'Users',
                              color: Colors.orange,
                              radius: 50,
                              titleStyle: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                            PieChartSectionData(
                              value: 1.0, // Admin count
                              title: 'Admins',
                              color: Colors.blue,
                              radius: 50,
                              titleStyle: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _LegendItem(color: AppTheme.primaryRed, text: 'Donors'),
                        SizedBox(height: 6),
                        _LegendItem(
                          color: Colors.orange,
                          text: 'Regular Users',
                        ),
                        SizedBox(height: 6),
                        _LegendItem(color: Colors.blue, text: 'Admins'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatMetricCard(
    String title,
    String count,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey,
                  ),
                ),
                Icon(icon, color: color, size: 20),
              ],
            ),
            Text(
              count,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersTab() {
    return FutureBuilder<List<UserModel>>(
      future: _dbService.getAllUsers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final users = snapshot.data ?? [];
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: users.length,
          itemBuilder: (context, index) {
            final u = users[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: u.role == 'donor'
                      ? AppTheme.primaryRed.withOpacity(0.1)
                      : Colors.grey.withOpacity(0.1),
                  child: Icon(
                    Icons.person,
                    color: u.role == 'donor'
                        ? AppTheme.primaryRed
                        : Colors.grey,
                  ),
                ),
                title: Text(
                  u.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Role: ${u.role.toUpperCase()} • Group: ${u.bloodGroup} • ${u.city}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () {
                    // Delete User logic
                    _dbService.deleteUser(u.uid);
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Account for ${u.name} deleted successfully.',
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRequestsTab(RequestsProvider requestsProvider) {
    final list = requestsProvider.requests;
    return list.isEmpty
        ? const Center(child: Text('No emergency blood requests posted.'))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final req = list[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.red.withOpacity(0.1),
                    child: Text(
                      req.bloodGroup,
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    req.hospitalName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'Requester: ${req.requesterName} • Units: ${req.unitsRequired} • Status: ${req.status.toUpperCase()}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_forever, color: Colors.red),
                    onPressed: () async {
                      await _dbService.deleteRequest(req.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Emergency request removed.'),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          );
  }

  Widget _buildAnnouncementsTab(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: GlassmorphicContainer(
        padding: const EdgeInsets.all(20.0),
        bgGradientColor1: isDark
            ? Colors.white.withOpacity(0.02)
            : Colors.black.withOpacity(0.01),
        bgGradientColor2: isDark
            ? Colors.white.withOpacity(0.06)
            : Colors.black.withOpacity(0.04),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Broadcast Emergency Announcement',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryRed,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _announcementTitleController,
              decoration: InputDecoration(
                labelText: 'Alert Title',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _announcementContentController,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: 'Alert Message Content',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedUrgency,
              decoration: InputDecoration(
                labelText: 'Urgency Classification',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'normal',
                  child: Text('Normal (Information Campaign)'),
                ),
                DropdownMenuItem(
                  value: 'high',
                  child: Text('High Priority Alert'),
                ),
                DropdownMenuItem(
                  value: 'critical',
                  child: Text('Critical Shortage Alert'),
                ),
              ],
              onChanged: (val) => setState(() => _selectedUrgency = val!),
            ),
            const SizedBox(height: 28),
            CustomButton(
              text: 'Publish Announcement',
              onPressed: _submitAnnouncement,
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String text;

  const _LegendItem({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
