import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/glassmorphic_container.dart';
import '../providers/auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _ageController = TextEditingController();
  final _contactController = TextEditingController();
  final _cityController = TextEditingController();
  
  String _selectedBloodGroup = 'O+';
  String _selectedGender = 'Male';
  bool _isDonor = true;
  bool _isLoadingLocation = false;
  
  double _latitude = 31.9539; // Default Amman coordinates
  double _longitude = 35.9106;

  final List<String> _bloodGroups = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];
  final List<String> _genders = ['Male', 'Female', 'Other'];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _ageController.dispose();
    _contactController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _getUserLocation() async {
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
            const SnackBar(content: Text('GPS Coordinates captured successfully!'), backgroundColor: Colors.green),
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
      final success = await authProvider.register(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        bloodGroup: _selectedBloodGroup,
        age: int.tryParse(_ageController.text) ?? 25,
        gender: _selectedGender,
        city: _cityController.text.isEmpty ? 'Amman' : _cityController.text,
        latitude: _latitude,
        longitude: _longitude,
        contactNumber: _contactController.text,
        isDonor: _isDonor,
      );

      if (success) {
        if (mounted) {
          Navigator.pop(context); // Go back to login, which auto-logins or redirects
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Registration Successful!'), backgroundColor: Colors.green),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(authProvider.errorMessage ?? 'Registration failed.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
      ),
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF1A0910), const Color(0xFF0F0B0D)]
                    : [const Color(0xFFFFEBEE), const Color(0xFFFAFAFA)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  GlassmorphicContainer(
                    padding: const EdgeInsets.all(24.0),
                    bgGradientColor1: isDark ? Colors.white.withOpacity(0.03) : Colors.black.withOpacity(0.01),
                    bgGradientColor2: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Personal Information',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryRed),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _nameController,
                            decoration: InputDecoration(
                              labelText: 'Full Name',
                              prefixIcon: const Icon(Icons.person_outline),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            validator: (val) => val == null || val.isEmpty ? 'Please enter your name' : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: 'Email Address',
                              prefixIcon: const Icon(Icons.email_outlined),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            validator: (val) {
                              if (val == null || val.isEmpty) return 'Please enter your email';
                              if (!val.contains('@')) return 'Please enter a valid email';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: true,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            validator: (val) => val == null || val.length < 6 ? 'Password must be at least 6 chars' : null,
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Medical Profile',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryRed),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: _selectedBloodGroup,
                                  decoration: InputDecoration(
                                    labelText: 'Blood Group',
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  items: _bloodGroups.map((bg) => DropdownMenuItem(value: bg, child: Text(bg))).toList(),
                                  onChanged: (val) => setState(() => _selectedBloodGroup = val!),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: TextFormField(
                                  controller: _ageController,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    labelText: 'Age',
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  validator: (val) {
                                    if (val == null || val.isEmpty) return 'Enter age';
                                    final age = int.tryParse(val);
                                    if (age == null || age < 17 || age > 70) return 'Age must be 17-70';
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            value: _selectedGender,
                            decoration: InputDecoration(
                              labelText: 'Gender',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            items: _genders.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                            onChanged: (val) => setState(() => _selectedGender = val!),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Contact & Location',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryRed),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _contactController,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: 'Contact Number',
                              prefixIcon: const Icon(Icons.phone_outlined),
                              hintText: 'e.g. +962 79 123 4567',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            validator: (val) => val == null || val.isEmpty ? 'Please enter contact number' : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _cityController,
                            decoration: InputDecoration(
                              labelText: 'City',
                              prefixIcon: const Icon(Icons.location_city_outlined),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            validator: (val) => val == null || val.isEmpty ? 'Please enter city' : null,
                          ),
                          const SizedBox(height: 16),
                          // Capture GPS Button
                          InkWell(
                            onTap: _isLoadingLocation ? null : _getUserLocation,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade400),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.my_location, color: AppTheme.primaryRed),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      _isLoadingLocation 
                                          ? 'Fetching location...' 
                                          : 'Pin GPS Location (${_latitude.toStringAsFixed(4)}, ${_longitude.toStringAsFixed(4)})',
                                      style: TextStyle(fontSize: 14, color: isDark ? Colors.white70 : Colors.black87),
                                    ),
                                  ),
                                  if (_isLoadingLocation)
                                    const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          // Active Donor Toggle
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Register as Active Donor', style: TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: const Text('This will list your profile on the map and donor searches.'),
                            value: _isDonor,
                            activeColor: AppTheme.primaryRed,
                            onChanged: (val) => setState(() => _isDonor = val),
                          ),
                          const SizedBox(height: 32),
                          // Submit
                          CustomButton(
                            text: 'Register',
                            isLoading: authProvider.status == AuthStatus.authenticating,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
