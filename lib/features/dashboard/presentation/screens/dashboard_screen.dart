import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glassmorphic_container.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import '../providers/announcements_provider.dart';
import '../../../requests/presentation/providers/requests_provider.dart';
import '../../../requests/presentation/screens/create_request_screen.dart';
import '../../../donors/presentation/screens/donor_search_screen.dart';
import '../../../directory/presentation/screens/directory_screen.dart';
import '../../../history/presentation/screens/donation_history_screen.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import '../../../admin/presentation/screens/admin_panel_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  void _showAnnouncements(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        final announcements = Provider.of<AnnouncementsProvider>(context).announcements;
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Announcements & Alerts', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const Divider(),
              Expanded(
                child: announcements.isEmpty
                    ? const Center(child: Text('No active announcements.'))
                    : ListView.builder(
                        itemCount: announcements.length,
                        itemBuilder: (context, index) {
                          final ann = announcements[index];
                          Color alertColor = Colors.grey;
                          if (ann.urgency == 'critical') alertColor = Colors.red;
                          if (ann.urgency == 'high') alertColor = Colors.orange;

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: Icon(Icons.warning, color: alertColor),
                              title: Text(ann.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(ann.content),
                                  const SizedBox(height: 8),
                                  Text(
                                    DateFormat('MMM dd, yyyy - hh:mm a').format(ann.createdAt),
                                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final requestProvider = Provider.of<RequestsProvider>(context);
    final announcementProvider = Provider.of<AnnouncementsProvider>(context);
    
    final user = authProvider.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (user == null) {
      return const LoginScreen();
    }

    final activeCases = requestProvider.activeRequests;
    final announcements = announcementProvider.announcements;
    final criticalAnnouncements = announcements.where((a) => a.urgency == 'critical').toList();

    return Scaffold(
      body: Stack(
        children: [
          // Background subtle gradients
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
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Header Profile
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hello,',
                            style: TextStyle(fontSize: 16, color: isDark ? Colors.white60 : Colors.black54),
                          ),
                          Text(
                            user.name,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: Badge(
                              isLabelVisible: announcements.isNotEmpty,
                              label: Text('${announcements.length}'),
                              child: const Icon(Icons.notifications_none, size: 28),
                            ),
                            onPressed: () => _showAnnouncements(context),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const SettingsScreen()),
                              );
                            },
                            child: Hero(
                              tag: 'profile_avatar',
                              child: CircleAvatar(
                                radius: 24,
                                backgroundColor: AppTheme.primaryRed,
                                child: Text(
                                  user.name.substring(0, 1).toUpperCase(),
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Critical Alerts Banner (if any)
                  if (criticalAnnouncements.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: Colors.red.shade900.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.gpp_maybe, color: Colors.white, size: 30),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  criticalAnnouncements.first.title,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  criticalAnnouncements.first.content,
                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Stats & Quick Availability Switch Card
                  GlassmorphicContainer(
                    padding: const EdgeInsets.all(20),
                    bgGradientColor1: isDark ? Colors.white.withOpacity(0.04) : Colors.red.withOpacity(0.02),
                    bgGradientColor2: isDark ? Colors.white.withOpacity(0.08) : Colors.red.withOpacity(0.06),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.water_drop, color: AppTheme.primaryRed, size: 20),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Blood Type: ${user.bloodGroup}',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  user.isAvailable ? 'Available for Donation' : 'Unavailable',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: user.isAvailable ? Colors.green : Colors.orange,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            Switch(
                              value: user.isAvailable,
                              activeColor: AppTheme.primaryRed,
                              onChanged: (val) {
                                authProvider.updateAvailability(val);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(val
                                        ? 'You are now marked as available to donate blood!'
                                        : 'You are now marked as unavailable.'),
                                    backgroundColor: val ? Colors.green : Colors.orange,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        if (user.role == 'admin') ...[
                          const Divider(height: 24),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const AdminPanelScreen()),
                              );
                            },
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.admin_panel_settings, color: Colors.blue.shade300),
                                const SizedBox(width: 6),
                                const Text(
                                  'Access Admin Control Panel',
                                  style: TextStyle(color: AppTheme.primaryRed, fontWeight: FontWeight.bold),
                                ),
                                const Icon(Icons.chevron_right, color: AppTheme.primaryRed),
                              ],
                            ),
                          )
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Quick Actions Grid
                  const Text(
                    'Quick Actions',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 1.6,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    children: [
                      _buildQuickActionCard(
                        context,
                        title: 'Find Donors',
                        subtitle: 'Search nearby',
                        icon: Icons.search,
                        color: Colors.red.shade400,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DonorSearchScreen())),
                      ),
                      _buildQuickActionCard(
                        context,
                        title: 'Request Blood',
                        subtitle: 'Create alert',
                        icon: Icons.add_alert,
                        color: Colors.pink.shade400,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateRequestScreen())),
                      ),
                      _buildQuickActionCard(
                        context,
                        title: 'Hospitals Map',
                        subtitle: 'Blood Banks',
                        icon: Icons.map_outlined,
                        color: Colors.purple.shade400,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DirectoryScreen())),
                      ),
                      _buildQuickActionCard(
                        context,
                        title: 'My History',
                        subtitle: 'Badges & Stats',
                        icon: Icons.history_edu,
                        color: Colors.amber.shade600,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DonationHistoryScreen())),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // Nearby Urgent Cases Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Urgent Blood Requests',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      TextButton(
                        onPressed: () {
                          // Filter view (Optional)
                        },
                        child: const Text('View All', style: TextStyle(color: AppTheme.primaryRed)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Nearby Urgent Cases List
                  activeCases.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 24.0),
                            child: Text('No active emergency blood requests. All systems clear!'),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: activeCases.length > 5 ? 5 : activeCases.length,
                          itemBuilder: (context, index) {
                            final req = activeCases[index];
                            final timeAgo = DateTime.now().difference(req.createdAt).inHours;
                            final timeString = timeAgo == 0
                                ? 'Just now'
                                : '${timeAgo}h ago';

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              elevation: 2,
                              child: ListTile(
                                leading: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryRed.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    req.bloodGroup,
                                    style: const TextStyle(
                                      color: AppTheme.primaryRed,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  req.hospitalName,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Units required: ${req.unitsRequired} • $timeString'),
                                    if (req.notes.isNotEmpty)
                                      Text(
                                        req.notes,
                                        style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                                trailing: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                    backgroundColor: AppTheme.primaryRed,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  onPressed: () {
                                    // Accept Request logic
                                    if (req.requesterUid == user.uid) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text("You cannot accept your own request!")),
                                      );
                                      return;
                                    }
                                    requestProvider.acceptRequest(req.id, user.uid, user.name);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Accepted! You have committed to donate blood for ${req.requesterName}.'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  },
                                  child: const Text('Help', style: TextStyle(color: Colors.white, fontSize: 12)),
                                ),
                              ),
                            );
                          },
                        ),
                  const SizedBox(height: 50),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateRequestScreen())),
        label: const Text('Emergency Request'),
        icon: const Icon(Icons.add),
        backgroundColor: AppTheme.primaryRed,
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _buildQuickActionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: GlassmorphicContainer(
        padding: const EdgeInsets.all(12),
        borderRadius: 16,
        bgGradientColor1: color.withOpacity(isDark ? 0.08 : 0.05),
        bgGradientColor2: color.withOpacity(isDark ? 0.15 : 0.1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withOpacity(0.2),
              child: Icon(icon, color: color, size: 20),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 10, color: isDark ? Colors.white60 : Colors.black54),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
