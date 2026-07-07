import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/services/database_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/screens/login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _hideContact = false;
  bool _hideLocation = false;
  bool _requestsNotif = true;
  bool _remindersNotif = true;

  void _showDeleteAccountConfirm() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Account?', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          content: const Text(
            'This action is irreversible. All your profile information, donor records, and donation histories will be permanently deleted from the database.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                final authProvider = Provider.of<AuthProvider>(context, listen: false);
                final dbService = DatabaseService();
                final uid = authProvider.currentUser?.uid;
                
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Close settings screen
                
                if (uid != null) {
                  await authProvider.signOut();
                  await dbService.deleteUser(uid);
                }
              },
              child: const Text('Confirm Delete', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final dbService = Provider.of<DatabaseService>(context);
    
    final user = authProvider.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (user == null) {
      return const LoginScreen();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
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
                  // 1. PROFILE DETAILS
                  const Text('Account Profile', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryRed)),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: AppTheme.primaryRed,
                            child: Text(
                              user.name.substring(0, 1).toUpperCase(),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(user.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                Text(user.email, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryRed.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text('Blood Group: ${user.bloodGroup}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryRed)),
                                )
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 2. THEME & APP PREFERENCES
                  const Text('App Preferences', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryRed)),
                  const SizedBox(height: 12),
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: const Text('Dark Theme Mode'),
                          subtitle: const Text('Render layouts in midnight dark schemes'),
                          value: themeProvider.isDarkMode,
                          activeColor: AppTheme.primaryRed,
                          onChanged: (val) => themeProvider.toggleTheme(val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text('Emergency Broadcast Alerts'),
                          subtitle: const Text('Get alerts for nearby urgent cases'),
                          value: _requestsNotif,
                          activeColor: AppTheme.primaryRed,
                          onChanged: (val) => setState(() => _requestsNotif = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text('Donation Reminders'),
                          subtitle: const Text('Get notified when eligibility countdown resets'),
                          value: _remindersNotif,
                          activeColor: AppTheme.primaryRed,
                          onChanged: (val) => setState(() => _remindersNotif = val),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 3. PRIVACY CONTROLS
                  const Text('Privacy Options', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryRed)),
                  const SizedBox(height: 12),
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: const Text('Hide Contact Information'),
                          subtitle: const Text('Only verified hospitals can dial your phone'),
                          value: _hideContact,
                          activeColor: AppTheme.primaryRed,
                          onChanged: (val) => setState(() => _hideContact = val),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text('Hide GPS Pins'),
                          subtitle: const Text('Display city region instead of precise location pin'),
                          value: _hideLocation,
                          activeColor: AppTheme.primaryRed,
                          onChanged: (val) => setState(() => _hideLocation = val),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 4. DEVELOPER CONFIG
                  const Text('Developer Sandbox Tools', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryRed)),
                  const SizedBox(height: 12),
                  Card(
                    child: SwitchListTile(
                      title: const Text('Use Mock Database'),
                      subtitle: const Text('Switches data queries to offline static databases'),
                      value: dbService.useMock,
                      activeColor: AppTheme.primaryRed,
                      onChanged: (val) {
                        dbService.setUseMock(val);
                      },
                    ),
                  ),
                  const SizedBox(height: 32),

                  // 5. BUTTONS (SIGN OUT & DELETE)
                  CustomButton(
                    text: 'Sign Out',
                    gradient: const LinearGradient(colors: [Colors.grey, Colors.blueGrey]),
                    onPressed: () async {
                      await authProvider.signOut();
                      if (mounted) {
                        Navigator.pop(context); // Close Settings
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  // Danger Zone delete account
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _showDeleteAccountConfirm,
                      child: const Text('Delete Account Profile', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 50),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
