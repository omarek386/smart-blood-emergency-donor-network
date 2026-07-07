import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/glassmorphic_container.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/requests_provider.dart';

class CreateRequestScreen extends StatefulWidget {
  const CreateRequestScreen({super.key});

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _hospitalNameController = TextEditingController();
  final _hospitalAddressController = TextEditingController();
  final _notesController = TextEditingController();
  final _unitsController = TextEditingController(text: '1');
  
  String _selectedBloodGroup = 'O+';
  bool _isLoadingLocation = false;
  double _latitude = 31.9539; // Default Amman coordinates
  double _longitude = 35.9106;

  final List<String> _bloodGroups = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];

  @override
  void dispose() {
    _hospitalNameController.dispose();
    _hospitalAddressController.dispose();
    _notesController.dispose();
    _unitsController.dispose();
    super.dispose();
  }

  Future<void> _getHospitalLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      
      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        setState(() {
          _latitude = position.latitude;
          _longitude = position.longitude;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Hospital GPS location attached!'), backgroundColor: Colors.green),
          );
        }
      } else {
        throw Exception('Location permission denied.');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not fetch location: $e. Using default coordinates.'), backgroundColor: Colors.orange),
        );
      }
    } finally {
      setState(() => _isLoadingLocation = false);
    }
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final requestProvider = Provider.of<RequestsProvider>(context, listen: false);
      
      final currentUser = authProvider.currentUser;
      if (currentUser == null) return;

      await requestProvider.createRequest(
        requesterUid: currentUser.uid,
        requesterName: currentUser.name,
        bloodGroup: _selectedBloodGroup,
        unitsRequired: int.tryParse(_unitsController.text) ?? 1,
        hospitalName: _hospitalNameController.text,
        hospitalAddress: _hospitalAddressController.text,
        latitude: _latitude,
        longitude: _longitude,
        notes: _notesController.text,
      );

      if (mounted) {
        Navigator.pop(context); // Close create request screen
        showDialog(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 28),
                  SizedBox(width: 8),
                  Text('Emergency Broadcasted'),
                ],
              ),
              content: const Text(
                'Your emergency blood request has been successfully created. Donors matching your required blood type in the vicinity will receive an instant notification.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Emergency Request'),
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
              child: Form(
                key: _formKey,
                child: GlassmorphicContainer(
                  padding: const EdgeInsets.all(20.0),
                  bgGradientColor1: isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.01),
                  bgGradientColor2: isDark ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.04),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Request Details',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryRed),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedBloodGroup,
                              decoration: InputDecoration(
                                labelText: 'Required Blood Group',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: _bloodGroups.map((bg) => DropdownMenuItem(value: bg, child: Text(bg))).toList(),
                              onChanged: (val) => setState(() => _selectedBloodGroup = val!),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _unitsController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'Units Needed',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              validator: (val) {
                                if (val == null || val.isEmpty) return 'Enter units';
                                final u = int.tryParse(val);
                                if (u == null || u <= 0 || u > 10) return 'Enter 1 - 10';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _hospitalNameController,
                        decoration: InputDecoration(
                          labelText: 'Hospital Name',
                          prefixIcon: const Icon(Icons.local_hospital_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (val) => val == null || val.isEmpty ? 'Please enter hospital name' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _hospitalAddressController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: 'Hospital Address / City',
                          prefixIcon: const Icon(Icons.location_on_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (val) => val == null || val.isEmpty ? 'Please enter hospital address' : null,
                      ),
                      const SizedBox(height: 16),
                      // Location Capture Row
                      InkWell(
                        onTap: _isLoadingLocation ? null : _getHospitalLocation,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade400),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.gps_fixed, color: AppTheme.primaryRed),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _isLoadingLocation 
                                      ? 'Capturing GPS...' 
                                      : 'Capture Hospital GPS (${_latitude.toStringAsFixed(4)}, ${_longitude.toStringAsFixed(4)})',
                                  style: TextStyle(fontSize: 14, color: isDark ? Colors.white70 : Colors.black87),
                                ),
                              ),
                              if (_isLoadingLocation)
                                const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'Emergency Notes',
                          hintText: 'e.g. Critical condition, patient is in ICU. Need immediate assistance.',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (val) => val == null || val.isEmpty ? 'Please enter some details' : null,
                      ),
                      const SizedBox(height: 28),
                      CustomButton(
                        text: 'Broadcast Request',
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
