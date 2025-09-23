import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../auth/mock_auth_service.dart';
import '../database/local_database.dart';
import '../models/user_profile.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final MockAuthService _authService = MockAuthService();
  final LocalDatabase _database = LocalDatabase.instance;
  
  UserProfile? _userProfile;
  bool _isLoading = true;
  bool _isEditing = false;
  bool _isSaving = false;
  
  // Form controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _pincodeController = TextEditingController();
  
  DateTime? _selectedDateOfBirth;
  String? _selectedGender;
  File? _selectedProfileImage;
  
  final List<String> _genderOptions = ['Male', 'Female', 'Other', 'Prefer not to say'];

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  Future<void> _loadUserProfile() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final phoneNumber = _authService.currentUser ?? '';
      if (phoneNumber.isNotEmpty) {
        final profileData = await _database.getUserProfile(phoneNumber);
        
        if (profileData != null) {
          _userProfile = UserProfile.fromMap(profileData);
          _populateControllers();
        } else {
          // Create a new profile if none exists
          _userProfile = null;
          _clearControllers();
        }
      }
    } catch (e) {
      debugPrint('Error loading user profile: $e');
      _showSnackBar('Failed to load profile', Colors.red);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _populateControllers() {
    if (_userProfile != null) {
      _nameController.text = _userProfile!.name ?? '';
      _emailController.text = _userProfile!.email ?? '';
      _addressController.text = _userProfile!.address ?? '';
      _cityController.text = _userProfile!.city ?? '';
      _stateController.text = _userProfile!.state ?? '';
      _pincodeController.text = _userProfile!.pincode ?? '';
      _selectedDateOfBirth = _userProfile!.dateOfBirth;
      _selectedGender = _userProfile!.gender;
    }
  }

  void _clearControllers() {
    _nameController.clear();
    _emailController.clear();
    _addressController.clear();
    _cityController.clear();
    _stateController.clear();
    _pincodeController.clear();
    _selectedDateOfBirth = null;
    _selectedGender = null;
  }

  Future<void> _pickProfileImage() async {
    try {
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      
      if (picked != null) {
        setState(() {
          _selectedProfileImage = File(picked.path);
        });
      }
    } catch (e) {
      debugPrint('Error picking profile image: $e');
      _showSnackBar('Failed to pick image', Colors.red);
    }
  }

  Future<void> _selectDateOfBirth() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDateOfBirth ?? DateTime.now().subtract(const Duration(days: 365 * 25)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    
    if (picked != null) {
      setState(() {
        _selectedDateOfBirth = picked;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty) {
      _showSnackBar('Please enter your name', Colors.red);
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final phoneNumber = _authService.currentUser ?? '';
      String? profileImageUrl;
      
      // Save profile image if selected
      if (_selectedProfileImage != null) {
        final savedPath = await _database.copyProfileImageToAppDir(_selectedProfileImage!);
        profileImageUrl = 'file://$savedPath';
      } else if (_userProfile?.profileImageUrl != null) {
        profileImageUrl = _userProfile!.profileImageUrl;
      }

      final profileData = {
        'phone_number': phoneNumber,
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
        'profile_image_url': profileImageUrl,
        'address': _addressController.text.trim().isEmpty ? null : _addressController.text.trim(),
        'city': _cityController.text.trim().isEmpty ? null : _cityController.text.trim(),
        'state': _stateController.text.trim().isEmpty ? null : _stateController.text.trim(),
        'pincode': _pincodeController.text.trim().isEmpty ? null : _pincodeController.text.trim(),
        'date_of_birth': _selectedDateOfBirth?.toIso8601String(),
        'gender': _selectedGender,
      };

      await _database.insertOrUpdateUserProfile(profileData);
      
      _showSnackBar('Profile saved successfully!', Colors.green);
      
      setState(() {
        _isEditing = false;
        _selectedProfileImage = null;
      });
      
      // Reload the profile to get the updated data
      await _loadUserProfile();
      
    } catch (e) {
      debugPrint('Error saving profile: $e');
      _showSnackBar('Failed to save profile', Colors.red);
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  void _showSnackBar(String message, Color color) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildProfileImage() {
    Widget imageWidget;
    
    if (_selectedProfileImage != null) {
      imageWidget = Image.file(
        _selectedProfileImage!,
        width: 120,
        height: 120,
        fit: BoxFit.cover,
      );
    } else if (_userProfile?.profileImageUrl != null) {
      final imageUrl = _userProfile!.profileImageUrl!;
      if (imageUrl.startsWith('file://')) {
        imageWidget = Image.file(
          File(imageUrl.replaceFirst('file://', '')),
          width: 120,
          height: 120,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildDefaultAvatar(),
        );
      } else {
        imageWidget = Image.network(
          imageUrl,
          width: 120,
          height: 120,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildDefaultAvatar(),
        );
      }
    } else {
      imageWidget = _buildDefaultAvatar();
    }

    return Stack(
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey.shade300, width: 2),
          ),
          child: ClipOval(child: imageWidget),
        ),
        if (_isEditing)
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.green.shade700,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: IconButton(
                icon: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                onPressed: _pickProfileImage,
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDefaultAvatar() {
    final initials = _userProfile?.initials ?? _authService.currentUser?.substring(0, 1) ?? '?';
    return Container(
      width: 120,
      height: 120,
      color: Colors.green.shade100,
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            fontSize: 48,
            fontWeight: FontWeight.bold,
            color: Colors.green.shade700,
          ),
        ),
      ),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required String? value,
    Widget? trailing,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: Icon(icon, color: Colors.green.shade600),
        title: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade600,
          ),
        ),
        subtitle: Text(
          value ?? 'Not provided',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: value != null ? Colors.black87 : Colors.grey.shade400,
          ),
        ),
        trailing: trailing,
      ),
    );
  }

  Widget _buildEditField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int? maxLines,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines ?? 1,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Profile'),
          backgroundColor: Colors.green.shade800,
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Colors.green.shade800,
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                setState(() {
                  _isEditing = true;
                });
              },
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () {
                    setState(() {
                      _isEditing = false;
                      _selectedProfileImage = null;
                    });
                    _populateControllers();
                  },
                  child: const Text('Cancel', style: TextStyle(color: Colors.white)),
                ),
                TextButton(
                  onPressed: _isSaving ? null : _saveProfile,
                  child: _isSaving 
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('Save', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile Image
            Center(child: _buildProfileImage()),
            
            const SizedBox(height: 24),

            if (_isEditing) ...[
              // Edit Mode
              _buildEditField(
                controller: _nameController,
                label: 'Full Name *',
                icon: Icons.person,
              ),
              _buildEditField(
                controller: _emailController,
                label: 'Email',
                icon: Icons.email,
                keyboardType: TextInputType.emailAddress,
              ),
              
              // Date of Birth Picker
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: InkWell(
                  onTap: _selectDateOfBirth,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date of Birth',
                      prefixIcon: Icon(Icons.calendar_today),
                      border: OutlineInputBorder(),
                    ),
                    child: Text(
                      _selectedDateOfBirth != null
                          ? DateFormat('dd/MM/yyyy').format(_selectedDateOfBirth!)
                          : 'Select date',
                      style: TextStyle(
                        color: _selectedDateOfBirth != null ? Colors.black87 : Colors.grey.shade600,
                      ),
                    ),
                  ),
                ),
              ),
              
              // Gender Dropdown
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedGender,
                  items: _genderOptions
                      .map((gender) => DropdownMenuItem(
                            value: gender,
                            child: Text(gender),
                          ))
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedGender = value;
                    });
                  },
                  decoration: const InputDecoration(
                    labelText: 'Gender',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              
              _buildEditField(
                controller: _addressController,
                label: 'Address',
                icon: Icons.home,
                maxLines: 2,
              ),
              _buildEditField(
                controller: _cityController,
                label: 'City',
                icon: Icons.location_city,
              ),
              _buildEditField(
                controller: _stateController,
                label: 'State',
                icon: Icons.map,
              ),
              _buildEditField(
                controller: _pincodeController,
                label: 'Pincode',
                icon: Icons.local_post_office,
                keyboardType: TextInputType.number,
              ),
              
            ] else ...[
              // View Mode
              _buildInfoTile(
                icon: Icons.phone,
                label: 'Phone Number',
                value: _authService.currentUser,
              ),
              _buildInfoTile(
                icon: Icons.person,
                label: 'Full Name',
                value: _userProfile?.name,
              ),
              _buildInfoTile(
                icon: Icons.email,
                label: 'Email',
                value: _userProfile?.email,
              ),
              _buildInfoTile(
                icon: Icons.calendar_today,
                label: 'Date of Birth',
                value: _userProfile?.dateOfBirth != null
                    ? DateFormat('dd/MM/yyyy').format(_userProfile!.dateOfBirth!)
                    : null,
              ),
              _buildInfoTile(
                icon: Icons.person_outline,
                label: 'Gender',
                value: _userProfile?.gender,
              ),
              _buildInfoTile(
                icon: Icons.home,
                label: 'Address',
                value: _userProfile?.address,
              ),
              _buildInfoTile(
                icon: Icons.location_city,
                label: 'City',
                value: _userProfile?.city,
              ),
              _buildInfoTile(
                icon: Icons.map,
                label: 'State',
                value: _userProfile?.state,
              ),
              _buildInfoTile(
                icon: Icons.local_post_office,
                label: 'Pincode',
                value: _userProfile?.pincode,
              ),
              
              const SizedBox(height: 24),
              
              if (_userProfile == null)
                Card(
                  color: Colors.blue.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Icon(Icons.person_add, size: 48, color: Colors.blue.shade600),
                        const SizedBox(height: 12),
                        Text(
                          'Complete Your Profile',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Add your details to personalize your experience and help authorities contact you if needed.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.blue.shade600),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _isEditing = true;
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue.shade600,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Add Profile Information'),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
