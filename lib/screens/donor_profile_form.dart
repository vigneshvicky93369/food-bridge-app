import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:food_bridge/services/auth_service.dart';
import 'package:food_bridge/services/storage_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'home_screen.dart';

class DonorProfileForm extends StatefulWidget {
  const DonorProfileForm({super.key});

  @override
  State<DonorProfileForm> createState() => _DonorProfileFormState();
}

class _DonorProfileFormState extends State<DonorProfileForm> {
  final _formKey = GlobalKey<FormState>();
  final AuthService _auth = AuthService();
  final StorageService _storage = StorageService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isLoading = false;

  // Form fields
  String _donorName = '';
  String _contactNumber = '';
  String _email = '';
  String _organizationName = '';
  String _address = '';
  String _city = '';
  String _state = '';
  String _pincode = '';
  String? _fssaiCertificatePath;
  Map<String, dynamic>? _fssaiCertificateData;

  Future<void> _pickCertificate() async {
    final result = await _storage.pickFile();
    if (result != null && result.files.single.path != null) {
      setState(() {
        _fssaiCertificatePath = result.files.single.path;
        _fssaiCertificateData = null; // Reset data if new file selected
      });
    }
  }

  Future<void> _viewCertificate() async {
    if (_fssaiCertificateData?['certificateUrl'] != null) {
      final url = _fssaiCertificateData!['certificateUrl'] as String;
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      }
    }
  }

  Future<void> _submitProfile() async {
    if (!_formKey.currentState!.validate()) return;
    if (_fssaiCertificatePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload FSSAI certificate')),
      );
      return;
    }
    setState(() {
      _isLoading = true;
    });
    try {
      // Upload certificate to Cloudinary
      print('📁 Uploading certificate from path: $_fssaiCertificatePath');
      _fssaiCertificateData = await _storage.uploadFile(
        path: _fssaiCertificatePath!,
        userId: _auth.currentUser!.uid,
        fileType: 'fssai',
      );
      print('✅ Certificate uploaded! Data: $_fssaiCertificateData');

      // Save donor profile to Firestore
      print('💾 Saving donor profile to Firestore...');
      await _firestore
          .collection('donorProfiles')
          .doc(_auth.currentUser!.uid)
          .set({
        'uid': _auth.currentUser!.uid,
        'donorName': _donorName,
        'contactNumber': _contactNumber,
        'email': _email,
        'organizationName': _organizationName,
        'address': _address,
        'city': _city,
        'state': _state,
        'pincode': _pincode,
        'fssaiCertificateUrl': _fssaiCertificateData?['certificateUrl'],
        'fileName': _fssaiCertificateData?['fileName'],
        'uploadedAt': _fssaiCertificateData?['uploadedAt'],
        'createdAt': FieldValue.serverTimestamp(),
      });
      print('✅ Donor profile saved!');

      // Set active role to donor
      print('🔄 Setting active role to donor...');
      await _firestore.collection('users').doc(_auth.currentUser!.uid).update({
        'activeRole': 'donor',
      });
      print('✅ Active role set!');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile saved successfully!'),
            backgroundColor: Color(0xFF4CAF50),
          ),
        );
        // Navigate to home screen
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => HomeScreen()),
        );
      }
    } catch (e, stackTrace) {
      print('❌ Error: $e');
      print('❌ Stack trace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildCertificatePreview() {
    if (_fssaiCertificatePath == null) {
      return const SizedBox.shrink();
    }

    final file = File(_fssaiCertificatePath!);
    final fileName = _fssaiCertificatePath!.split('/').last;
    final isImage = fileName.endsWith('.jpg') || fileName.endsWith('.png');

    return Column(
      children: [
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[300]!),
            borderRadius: BorderRadius.circular(12),
            color: Colors.white,
          ),
          child: Column(
            children: [
              if (isImage)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    file,
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.picture_as_pdf,
                      size: 80, color: Colors.red),
                ),
              const SizedBox(height: 12),
              Text(
                fileName,
                style: const TextStyle(fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Donor Profile'),
        backgroundColor: const Color(0xFF4CAF50),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Complete Your Profile',
                    style:
                        TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                const Text('Please fill in all the required details',
                    style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 32),

                // Donor Name
                TextFormField(
                  decoration: InputDecoration(
                    labelText: 'Donor Name',
                    prefixIcon: const Icon(Icons.person_outline),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter donor name';
                    }
                    return null;
                  },
                  onChanged: (value) => _donorName = value,
                ),
                const SizedBox(height: 16),

                // Contact Number
                TextFormField(
                  decoration: InputDecoration(
                    labelText: 'Contact Number',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter contact number';
                    }
                    return null;
                  },
                  onChanged: (value) => _contactNumber = value,
                ),
                const SizedBox(height: 16),

                // Email
                TextFormField(
                  decoration: InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter email address';
                    }
                    return null;
                  },
                  onChanged: (value) => _email = value,
                ),
                const SizedBox(height: 16),

                // Organization Name (Optional)
                TextFormField(
                  decoration: InputDecoration(
                    labelText: 'Organization Name (Optional)',
                    prefixIcon: const Icon(Icons.business_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  onChanged: (value) => _organizationName = value,
                ),
                const SizedBox(height: 16),

                // Address
                TextFormField(
                  decoration: InputDecoration(
                    labelText: 'Address',
                    prefixIcon: const Icon(Icons.location_on_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter address';
                    }
                    return null;
                  },
                  onChanged: (value) => _address = value,
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    // City
                    Expanded(
                      child: TextFormField(
                        decoration: InputDecoration(
                          labelText: 'City',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter city';
                          }
                          return null;
                        },
                        onChanged: (value) => _city = value,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // State
                    Expanded(
                      child: TextFormField(
                        decoration: InputDecoration(
                          labelText: 'State',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter state';
                          }
                          return null;
                        },
                        onChanged: (value) => _state = value,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Pincode
                TextFormField(
                  decoration: InputDecoration(
                    labelText: 'Pincode',
                    prefixIcon: const Icon(Icons.local_post_office_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter pincode';
                    }
                    return null;
                  },
                  onChanged: (value) => _pincode = value,
                ),
                const SizedBox(height: 24),

                // FSSAI Certificate Upload
                const Text('FSSAI Certificate',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pickCertificate,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.grey[50],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.file_upload_outlined, size: 40),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _fssaiCertificatePath == null
                                    ? 'Tap to upload certificate'
                                    : _fssaiCertificatePath!.split('/').last,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'PDF, JPG, PNG formats only',
                                style:
                                    TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Certificate Preview
                _buildCertificatePreview(),

                const SizedBox(height: 32),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submitProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : const Text('Complete Profile',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
