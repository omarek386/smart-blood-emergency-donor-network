import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/services/database_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/location_helper.dart';
import '../../../../core/widgets/glassmorphic_container.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class DonorSearchScreen extends StatefulWidget {
  const DonorSearchScreen({super.key});

  @override
  State<DonorSearchScreen> createState() => _DonorSearchScreenState();
}

class _DonorSearchScreenState extends State<DonorSearchScreen> {
  final DatabaseService _dbService = DatabaseService();
  String _selectedBloodGroup = 'All';
  double _searchDistance = 25.0; // In km
  String _searchQuery = '';
  
  final List<String> _bloodGroups = ['All', 'A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];

  Future<void> _makeCall(String phoneNumber) async {
    final Uri url = Uri.parse('tel:${phoneNumber.replaceAll(' ', '')}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not launch dialer for $phoneNumber')),
        );
      }
    }
  }

  Future<void> _sendSMS(String phoneNumber, String message) async {
    final Uri url = Uri.parse('sms:${phoneNumber.replaceAll(' ', '')}?body=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not launch messaging for $phoneNumber')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final currentUser = authProvider.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (currentUser == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    // Center coordinates for user
    final double userLat = currentUser.latitude;
    final double userLng = currentUser.longitude;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Find Blood Donors'),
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
            child: Column(
              children: [
                // Filters Header Panel
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: GlassmorphicContainer(
                    padding: const EdgeInsets.all(16),
                    bgGradientColor1: isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.01),
                    bgGradientColor2: isDark ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.04),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Search Bar
                        TextField(
                          decoration: InputDecoration(
                            hintText: 'Search by city or name...',
                            prefixIcon: const Icon(Icons.search),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            contentPadding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
                        ),
                        const SizedBox(height: 16),
                        
                        // Blood group selector label
                        const Text(
                          'Blood Group Requirement',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primaryRed),
                        ),
                        const SizedBox(height: 8),
                        
                        // Horizontal chip list
                        SizedBox(
                          height: 40,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: _bloodGroups.length,
                            itemBuilder: (context, index) {
                              final bg = _bloodGroups[index];
                              final isSelected = _selectedBloodGroup == bg;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8.0),
                                child: ChoiceChip(
                                  label: Text(bg),
                                  selected: isSelected,
                                  selectedColor: AppTheme.primaryRed,
                                  backgroundColor: isDark ? const Color(0xFF2C2C2C) : Colors.white,
                                  labelStyle: TextStyle(
                                    color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                                    fontWeight: FontWeight.bold,
                                  ),
                                  onSelected: (val) {
                                    if (val) setState(() => _selectedBloodGroup = bg);
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Distance slider label
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Search Radius',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primaryRed),
                            ),
                            Text(
                              '${_searchDistance.toInt()} km',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ],
                        ),
                        Slider(
                          value: _searchDistance,
                          min: 5,
                          max: 100,
                          divisions: 19,
                          activeColor: AppTheme.primaryRed,
                          onChanged: (val) => setState(() => _searchDistance = val),
                        ),
                      ],
                    ),
                  ),
                ),

                // Donors List
                Expanded(
                  child: StreamBuilder<List<UserModel>>(
                    stream: _dbService.getDonorsStream(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      
                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return const Center(child: Text('No active blood donors found.'));
                      }

                      // Apply Client Filters
                      final donors = snapshot.data!.where((donor) {
                        // 1. Exclude current user
                        if (donor.uid == currentUser.uid) return false;
                        
                        // 2. Must be available
                        if (!donor.isAvailable) return false;

                        // 3. Match blood group
                        if (_selectedBloodGroup != 'All' && donor.bloodGroup != _selectedBloodGroup) {
                          return false;
                        }

                        // 4. Match search query (Name or City)
                        if (_searchQuery.isNotEmpty) {
                          final nameMatch = donor.name.toLowerCase().contains(_searchQuery);
                          final cityMatch = donor.city.toLowerCase().contains(_searchQuery);
                          if (!nameMatch && !cityMatch) return false;
                        }

                        // 5. Match distance constraint
                        final distance = LocationHelper.calculateDistance(
                          userLat,
                          userLng,
                          donor.latitude,
                          donor.longitude,
                        );
                        return distance <= _searchDistance;
                      }).toList();

                      // Sort by distance (closest first)
                      donors.sort((a, b) {
                        final distA = LocationHelper.calculateDistance(userLat, userLng, a.latitude, a.longitude);
                        final distB = LocationHelper.calculateDistance(userLat, userLng, b.latitude, b.longitude);
                        return distA.compareTo(distB);
                      });

                      if (donors.isEmpty) {
                        return const Center(child: Text('No donors match your current search criteria.'));
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: donors.length,
                        itemBuilder: (context, index) {
                          final donor = donors[index];
                          final distance = LocationHelper.calculateDistance(
                            userLat,
                            userLng,
                            donor.latitude,
                            donor.longitude,
                          );

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                children: [
                                  // Blood Group Ring
                                  Container(
                                    height: 55,
                                    width: 55,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(color: AppTheme.primaryRed, width: 2),
                                      color: AppTheme.primaryRed.withOpacity(0.08),
                                    ),
                                    child: Center(
                                      child: Text(
                                        donor.bloodGroup,
                                        style: const TextStyle(
                                          color: AppTheme.primaryRed,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  
                                  // Details Column
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          donor.name,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                        ),
                                        const SizedBox(height: 4),
                                        Text('${donor.gender}, ${donor.age} yrs • ${donor.city}'),
                                        const SizedBox(height: 2),
                                        Row(
                                          children: [
                                            const Icon(Icons.location_on, size: 14, color: AppTheme.primaryRed),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${distance.toStringAsFixed(1)} km away',
                                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  
                                  // Contact Buttons
                                  Column(
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.phone, color: Colors.green),
                                        onPressed: () => _makeCall(donor.contactNumber),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.message, color: Colors.blue),
                                        onPressed: () => _sendSMS(
                                          donor.contactNumber,
                                          'Hello ${donor.name}, this is $currentUser.name from RedSaver network. We urgently need ${donor.bloodGroup} blood at our nearby medical location. Are you available to help?',
                                        ),
                                      ),
                                    ],
                                  )
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
