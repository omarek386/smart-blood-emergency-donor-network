import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:smart_blood_donor_app/core/models/hospital_model.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glassmorphic_container.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/directory_provider.dart';

class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({super.key});

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final MapController _mapController = MapController();

  String _searchQuery = '';
  HospitalModel? _selectedHospitalOnMap;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _makeCall(String phoneNumber) async {
    final Uri url = Uri.parse('tel:${phoneNumber.replaceAll(' ', '')}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final directoryProvider = Provider.of<DirectoryProvider>(context);
    final currentUser = authProvider.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (currentUser == null)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final hospitals = directoryProvider.hospitals.where((h) {
      if (_searchQuery.isEmpty) return true;
      return h.name.toLowerCase().contains(_searchQuery) ||
          h.address.toLowerCase().contains(_searchQuery);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hospitals & Blood Banks'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryRed,
          labelColor: AppTheme.primaryRed,
          unselectedLabelColor: isDark ? Colors.white70 : Colors.black54,
          tabs: const [
            Tab(icon: Icon(Icons.list), text: 'Directory List'),
            Tab(icon: Icon(Icons.map), text: 'Interactive Map'),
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
            physics:
                const NeverScrollableScrollPhysics(), // Prevent map panning from swiping tabs
            children: [
              // 1. DIRECTORY LIST VIEW
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Search hospitals or cities...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onChanged: (val) => setState(
                        () => _searchQuery = val.trim().toLowerCase(),
                      ),
                    ),
                  ),
                  Expanded(
                    child: hospitals.isEmpty
                        ? const Center(child: Text('No hospitals found.'))
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            itemCount: hospitals.length,
                            itemBuilder: (context, index) {
                              final hosp = hospitals[index];
                              final isSaved = currentUser.savedHospitals
                                  .contains(hosp.id);

                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                child: ExpansionTile(
                                  leading: CircleAvatar(
                                    backgroundColor: hosp.isVerified
                                        ? Colors.green.withOpacity(0.1)
                                        : Colors.orange.withOpacity(0.1),
                                    child: Icon(
                                      Icons.local_hospital,
                                      color: hosp.isVerified
                                          ? Colors.green
                                          : Colors.orange,
                                    ),
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          hosp.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ),
                                      if (hosp.isVerified)
                                        const Icon(
                                          Icons.verified,
                                          color: Colors.blue,
                                          size: 16,
                                        ),
                                    ],
                                  ),
                                  subtitle: Text(
                                    hosp.address,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  trailing: IconButton(
                                    icon: Icon(
                                      isSaved
                                          ? Icons.bookmark
                                          : Icons.bookmark_border,
                                      color: isSaved
                                          ? AppTheme.primaryRed
                                          : null,
                                    ),
                                    onPressed: () => authProvider
                                        .toggleSavedHospital(hosp.id),
                                  ),
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                'Contact: ${hosp.contactNumber}',
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                ),
                                              ),
                                              ElevatedButton.icon(
                                                onPressed: () => _makeCall(
                                                  hosp.contactNumber,
                                                ),
                                                icon: const Icon(
                                                  Icons.call,
                                                  size: 14,
                                                  color: Colors.white,
                                                ),
                                                label: const Text(
                                                  'Call',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                                style: ElevatedButton.styleFrom(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                        vertical: 4,
                                                      ),
                                                  backgroundColor: Colors.green,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          const Text(
                                            'Blood Inventory Stocks (Units):',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: AppTheme.primaryRed,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: hosp.bloodStock.entries.map((
                                              entry,
                                            ) {
                                              return Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 4,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: AppTheme.primaryRed
                                                      .withOpacity(0.08),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                  border: Border.all(
                                                    color: AppTheme.primaryRed
                                                        .withOpacity(0.2),
                                                  ),
                                                ),
                                                child: Text(
                                                  '${entry.key}: ${entry.value}',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: AppTheme.primaryRed,
                                                  ),
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),

              // 2. INTERACTIVE MAP VIEW
              Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: LatLng(
                        currentUser.latitude,
                        currentUser.longitude,
                      ),
                      initialZoom: 12.0,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.smartBloodDonorApp',
                      ),
                      MarkerLayer(
                        markers: [
                          // Current User Marker
                          Marker(
                            point: LatLng(
                              currentUser.latitude,
                              currentUser.longitude,
                            ),
                            width: 50,
                            height: 50,
                            child: const Icon(
                              Icons.my_location,
                              color: Colors.blue,
                              size: 30,
                            ),
                          ),
                          // Hospital Markers
                          ...hospitals.map((hosp) {
                            return Marker(
                              point: LatLng(hosp.latitude, hosp.longitude),
                              width: 50,
                              height: 50,
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedHospitalOnMap = hosp;
                                  });
                                },
                                child: const Icon(
                                  Icons.location_on,
                                  color: AppTheme.primaryRed,
                                  size: 36,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ],
                  ),

                  // Top overlay notice
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 12,
                    child: Card(
                      color: isDark
                          ? Colors.grey.shade900.withOpacity(0.9)
                          : Colors.white.withOpacity(0.9),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 12,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16,
                              color: Colors.blue,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Red pins are Hospitals. Blue circle is your GPS.',
                              style: TextStyle(fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Hospital Detail overlay card when a marker is tapped
                  if (_selectedHospitalOnMap != null)
                    Positioned(
                      bottom: 16,
                      left: 16,
                      right: 16,
                      child: GlassmorphicContainer(
                        padding: const EdgeInsets.all(16),
                        bgGradientColor1: isDark
                            ? Colors.black.withOpacity(0.85)
                            : Colors.white.withOpacity(0.9),
                        bgGradientColor2: isDark
                            ? Colors.black.withOpacity(0.9)
                            : Colors.white.withOpacity(0.95),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Text(
                                        _selectedHospitalOnMap!.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      if (_selectedHospitalOnMap!.isVerified)
                                        const Icon(
                                          Icons.verified,
                                          color: Colors.blue,
                                          size: 18,
                                        ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close, size: 20),
                                  onPressed: () => setState(
                                    () => _selectedHospitalOnMap = null,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              _selectedHospitalOnMap!.address,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Call: ${_selectedHospitalOnMap!.contactNumber}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.call,
                                        color: Colors.green,
                                      ),
                                      onPressed: () => _makeCall(
                                        _selectedHospitalOnMap!.contactNumber,
                                      ),
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        currentUser.savedHospitals.contains(
                                              _selectedHospitalOnMap!.id,
                                            )
                                            ? Icons.bookmark
                                            : Icons.bookmark_border,
                                        color: AppTheme.primaryRed,
                                      ),
                                      onPressed: () {
                                        authProvider.toggleSavedHospital(
                                          _selectedHospitalOnMap!.id,
                                        );
                                        setState(
                                          () {},
                                        ); // refresh bookmark visual
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const Divider(),
                            const Text(
                              'Blood Stock Levels:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: AppTheme.primaryRed,
                              ),
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              height: 30,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: _selectedHospitalOnMap!
                                    .bloodStock
                                    .entries
                                    .map((entry) {
                                      return Container(
                                        margin: const EdgeInsets.only(right: 6),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primaryRed
                                              .withOpacity(0.08),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: Text(
                                          '${entry.key}: ${entry.value}',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.primaryRed,
                                          ),
                                        ),
                                      );
                                    })
                                    .toList(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
