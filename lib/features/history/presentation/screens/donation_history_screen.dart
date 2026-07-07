import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../../core/models/donation_model.dart';
import '../../../../core/services/database_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glassmorphic_container.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class DonationHistoryScreen extends StatelessWidget {
  const DonationHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;
    final dbService = DatabaseService();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    // Calculate days until eligible
    final isEligible = user.isEligible;
    final daysRemaining = user.daysUntilEligible;
    final progress = isEligible ? 1.0 : (90 - daysRemaining) / 90.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Donation Stats & Badges'),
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
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. ELIGIBILITY CIRCULAR COUNTDOWN CARD
                  GlassmorphicContainer(
                    padding: const EdgeInsets.all(20),
                    bgGradientColor1: isDark ? Colors.white.withOpacity(0.02) : Colors.red.withOpacity(0.02),
                    bgGradientColor2: isDark ? Colors.white.withOpacity(0.06) : Colors.red.withOpacity(0.06),
                    child: Row(
                      children: [
                        // Radial Progress Indicator
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              height: 90,
                              width: 90,
                              child: CircularProgressIndicator(
                                value: progress,
                                strokeWidth: 8,
                                backgroundColor: isDark ? Colors.white10 : Colors.red.withOpacity(0.1),
                                valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryRed),
                              ),
                            ),
                            Icon(
                              isEligible ? Icons.favorite : Icons.hourglass_empty,
                              color: AppTheme.primaryRed,
                              size: 32,
                            ),
                          ],
                        ),
                        const SizedBox(width: 24),
                        // Text Details
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Donation Status',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              const SizedBox(height: 6),
                              if (isEligible) ...[
                                const Text(
                                  'Eligible to Donate!',
                                  style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                const Text('You are physically ready to save a life today.', style: TextStyle(fontSize: 12)),
                              ] else ...[
                                Text(
                                  'Eligible in $daysRemaining days',
                                  style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                const Text('Minimum 90 days required between donations.', style: TextStyle(fontSize: 11, color: Colors.grey)),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // 2. GAMIFIED ACHIEVEMENT BADGES
                  const Text(
                    'Achievement Badges',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),

                  // Badge Stream Listener to dynamically lock/unlock
                  StreamBuilder<List<DonationModel>>(
                    stream: dbService.getDonationHistory(user.uid),
                    builder: (context, snapshot) {
                      final totalDonations = snapshot.hasData ? snapshot.data!.length : 0;

                      return GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: 0.85,
                        crossAxisSpacing: 12,
                        children: [
                          _buildBadge(
                            name: 'Bronze Drop',
                            description: 'First Donation',
                            icon: Icons.water_drop,
                            color: Colors.brown.shade400,
                            unlocked: totalDonations >= 1,
                          ),
                          _buildBadge(
                            name: 'Silver Savior',
                            description: '3+ Donations',
                            icon: Icons.verified_user,
                            color: Colors.grey.shade400,
                            unlocked: totalDonations >= 3,
                          ),
                          _buildBadge(
                            name: 'Ruby Hero',
                            description: '5+ Donations',
                            icon: Icons.workspace_premium,
                            color: AppTheme.primaryRed,
                            unlocked: totalDonations >= 5,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 28),

                  // 3. DONATION RECORD HISTORY LIST
                  const Text(
                    'Previous Donations',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  StreamBuilder<List<DonationModel>>(
                    stream: dbService.getDonationHistory(user.uid),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 24.0),
                            child: Text('No previous donations recorded on your profile.'),
                          ),
                        );
                      }

                      final list = snapshot.data!;

                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: list.length,
                        itemBuilder: (context, index) {
                          final don = list[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppTheme.primaryRed.withOpacity(0.1),
                                child: const Icon(Icons.favorite, color: AppTheme.primaryRed),
                              ),
                              title: Text(
                                don.hospitalName,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text('Recipient: ${don.recipientName} • ${don.units} Unit'),
                              trailing: Text(
                                DateFormat('MMM dd, yyyy').format(don.date),
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge({
    required String name,
    required String description,
    required IconData icon,
    required Color color,
    required bool unlocked,
  }) {
    return Column(
      children: [
        Container(
          height: 70,
          width: 70,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: unlocked ? color.withOpacity(0.15) : Colors.grey.withOpacity(0.1),
            border: Border.all(
              color: unlocked ? color : Colors.grey.shade400,
              width: 2.5,
            ),
          ),
          child: Icon(
            icon,
            color: unlocked ? color : Colors.grey.shade400,
            size: 36,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          name,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: unlocked ? null : Colors.grey,
          ),
          textAlign: TextAlign.center,
        ),
        Text(
          description,
          style: const TextStyle(fontSize: 9, color: Colors.grey),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
