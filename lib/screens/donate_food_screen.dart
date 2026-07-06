import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../models/food_donation.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/notification_service.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

class DonateFoodScreen extends StatefulWidget {
  const DonateFoodScreen({super.key});

  @override
  State<DonateFoodScreen> createState() => _DonateFoodScreenState();
}

class _DonateFoodScreenState extends State<DonateFoodScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _qtyController = TextEditingController();
  final _locationController = TextEditingController();
  final _locationSearchController = TextEditingController();
  final _contactController = TextEditingController();
  final AuthService _auth = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _selectedCategory = 'Cooked Food';
  String _selectedUnit = 'servings';
  String _selectedExpiry = 'Today evening';
  bool _isUrgent = false;
  bool _isLoading = false;
  File? _selectedImage;
  bool _showLocationSearch = false;
  bool _isGettingLocation = false;
  LatLng? _currentCoordinates; // Store the GPS coordinates

  final List<String> _categories = [
    'Cooked Food',
    'Bakery',
    'Fruits',
    'Vegetables',
    'Groceries',
    'Snacks'
  ];
  final List<String> _units = ['servings', 'kg', 'pieces', 'packets', 'litres'];
  final List<String> _expiries = [
    'Within 2 hours',
    'Today evening',
    'Tomorrow',
    'In 2 days',
    'This week'
  ];

  final List<String> _mockAddresses = [
    'Anna Nagar, Chennai',
    'T. Nagar, Chennai',
    'Adyar, Chennai',
    'Velachery, Chennai',
    'Tambaram, Chennai',
    'Porur, Chennai',
    'Chromepet, Chennai',
    'Guindy, Chennai',
    'Mylapore, Chennai',
    'Nungambakkam, Chennai'
  ];

  List<String> _filteredAddresses = [];

  @override
  void initState() {
    super.initState();
    _loadDonorProfile();
  }

  Future<void> _loadDonorProfile() async {
    if (_auth.currentUser == null) return;
    try {
      final donorDoc = await _firestore
          .collection('donorProfiles')
          .doc(_auth.currentUser!.uid)
          .get();
      if (donorDoc.exists) {
        final data = donorDoc.data() as Map<String, dynamic>;
        if (mounted) {
          setState(() {
            _contactController.text = data['contactNumber'] ?? '';
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading donor profile: $e');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _qtyController.dispose();
    _locationController.dispose();
    _locationSearchController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  void _onLocationSearchChanged(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredAddresses = List.from(_mockAddresses);
      } else {
        _filteredAddresses = _mockAddresses
            .where((a) => a.toLowerCase().contains(query.toLowerCase()))
            .toList();
        if (query.length > 2) {
          final customAddress = '$query, Chennai, Tamil Nadu';
          if (!_filteredAddresses.contains(customAddress)) {
            _filteredAddresses.add(customAddress);
          }
        }
      }
    });
  }

  void _selectAddress(String address) {
    setState(() {
      _locationController.text = address;
      _showLocationSearch = false;
      _filteredAddresses = [];
      _locationSearchController.clear();
    });
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isGettingLocation = true);
    try {
      // Check permissions
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content:
                    Text('Location services are disabled. Please enable GPS!')),
          );
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Location permissions are denied')),
            );
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Location permissions are permanently denied')),
          );
        }
        return;
      }

      // Get current position with high accuracy - wait for fresh location
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 0,
        ),
      );

      // Save the coordinates
      setState(() {
        _currentCoordinates = LatLng(position.latitude, position.longitude);
      });

      debugPrint('Got position: ${position.latitude}, ${position.longitude}');

      // Get address from coordinates
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      debugPrint('Got ${placemarks.length} placemarks');

      if (placemarks.isNotEmpty && mounted) {
        // Print all placemarks for debugging
        for (int i = 0; i < placemarks.length; i++) {
          debugPrint('Placemark $i: ${placemarks[i]}');
        }

        // Try all placemarks and pick the most detailed one
        Placemark? bestPlace;
        int bestScore = 0;

        for (final place in placemarks) {
          int score = 0;
          // Score based on how many detailed fields are available
          if (place.name != null && place.name!.isNotEmpty) score += 5;
          if (place.subThoroughfare != null &&
              place.subThoroughfare!.isNotEmpty) score += 4;
          if (place.thoroughfare != null && place.thoroughfare!.isNotEmpty)
            score += 3;
          if (place.street != null && place.street!.isNotEmpty) score += 2;
          if (place.subLocality != null && place.subLocality!.isNotEmpty)
            score += 1;

          if (score > bestScore) {
            bestScore = score;
            bestPlace = place;
          }
        }

        final place = bestPlace ?? placemarks.first;

        // Build detailed address
        List<String> addressParts = [];

        // Add details in logical order - prioritize thoroughfare/street first
        if (place.thoroughfare != null && place.thoroughfare!.isNotEmpty)
          addressParts.add(place.thoroughfare!);
        if (place.subThoroughfare != null && place.subThoroughfare!.isNotEmpty)
          addressParts.add(place.subThoroughfare!);
        if (place.street != null &&
            place.street!.isNotEmpty &&
            !addressParts.contains(place.street))
          addressParts.add(place.street!);
        if (place.name != null &&
            place.name!.isNotEmpty &&
            !addressParts.contains(place.name)) addressParts.add(place.name!);
        if (place.subLocality != null && place.subLocality!.isNotEmpty)
          addressParts.add(place.subLocality!);
        if (place.locality != null && place.locality!.isNotEmpty)
          addressParts.add(place.locality!);
        if (place.postalCode != null && place.postalCode!.isNotEmpty)
          addressParts.add(place.postalCode!);
        if (place.administrativeArea != null &&
            place.administrativeArea!.isNotEmpty)
          addressParts.add(place.administrativeArea!);

        final address = addressParts.join(', ');

        debugPrint('Final address: $address');

        // If the address looks wrong (only has postal code or similar), let user know
        if (addressParts.length <= 2 && mounted) {
          final lang = Provider.of<LanguageProvider>(context, listen: false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(lang.t('name') == 'Name'
                  ? 'Address might not be accurate. Please edit it manually!'
                  : 'முகவரி சரியாக இருக்காமல் போகலாம். தயவுசெய்து கைமுறையாக திருத்தவும்!'),
              duration: const Duration(seconds: 5),
            ),
          );
        }

        setState(() {
          _locationController.text = address.isNotEmpty
              ? address
              : '${place.locality ?? "Unknown Location"}, ${place.administrativeArea ?? ""}';
        });
      }
    } catch (e, stackTrace) {
      debugPrint('Error getting location: $e');
      debugPrint('Stack trace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to get location: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGettingLocation = false);
      }
    }
  }

  Future<void> _openGoogleMaps() async {
    try {
      // First try to get current location
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
        ),
      );

      final url =
          'https://www.google.com/maps/search/?api=1&query=${position.latitude},${position.longitude}';

      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open Google Maps')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (picked != null && mounted) {
        setState(() => _selectedImage = File(picked.path));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not pick image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showImagePickerOptions() {
    final theme = Provider.of<ThemeProvider>(context, listen: false);
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.getDividerColor(theme.isDarkMode),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              lang.t('shareFood') == 'Share Food'
                  ? 'Add Food Photo'
                  : 'உணவு புகைப்படத்தைச் சேர்க்கவும்',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: AppTheme.getTextDarkColor(theme.isDarkMode),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _ImageOptionBtn(
                  icon: Icons.camera_alt_rounded,
                  label: lang.t('cancel') == 'Cancel' ? 'Camera' : 'கேமரா',
                  color: AppTheme.primaryGreen,
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.camera);
                  },
                ),
                _ImageOptionBtn(
                  icon: Icons.photo_library_rounded,
                  label: lang.t('cancel') == 'Cancel' ? 'Gallery' : 'கேலரி',
                  color: AppTheme.accentOrange,
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.gallery);
                  },
                ),
                if (_selectedImage != null)
                  _ImageOptionBtn(
                    icon: Icons.delete_rounded,
                    label: lang.t('cancel') == 'Cancel' ? 'Remove' : 'அகற்று',
                    color: Colors.red,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _selectedImage = null);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context);
    final lang = Provider.of<LanguageProvider>(context);

    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(theme.isDarkMode),
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGreen,
        title: Text(
          lang.t('donateFood') == 'DONATE FOOD'
              ? 'Donate Food'
              : 'உணவு நன்கொடை',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        elevation: 0,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: _showLocationSearch ? 300 : 20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: _showImagePickerOptions,
                  child: Container(
                    height: 160,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppTheme.lightGreen.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppTheme.primaryGreen.withOpacity(0.4),
                          width: 2),
                    ),
                    child: _selectedImage != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.file(_selectedImage!, fit: BoxFit.cover),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Icon(Icons.edit,
                                        color: Colors.white, size: 16),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_a_photo_rounded,
                                  color: AppTheme.primaryGreen.withOpacity(0.7),
                                  size: 40),
                              const SizedBox(height: 8),
                              Text(
                                lang.t('shareFood') == 'Share Food'
                                    ? 'Add Food Photo'
                                    : 'உணவு புகைப்படத்தைச் சேர்க்கவும்',
                                style: const TextStyle(
                                    color: AppTheme.primaryGreen,
                                    fontWeight: FontWeight.w600),
                              ),
                              Text(
                                lang.t('shareFood') == 'Share Food'
                                    ? 'Tap to open Camera or Gallery'
                                    : 'கேமரா அல்லது கேலரியைத் திறக்க தட்டவும்',
                                style: const TextStyle(
                                    color: AppTheme.textGrey, fontSize: 12),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                _SectionLabel(
                    lang.t('donations') == 'Donations'
                        ? 'Food Details'
                        : 'உணவு விவரங்கள்',
                    theme.isDarkMode),
                const SizedBox(height: 10),
                TextField(
                  controller: _titleController,
                  style: TextStyle(
                      color: AppTheme.getTextDarkColor(theme.isDarkMode)),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.restaurant_rounded,
                        color: AppTheme.primaryGreen),
                    hintText: lang.t('name') == 'Name'
                        ? 'Food Title (e.g., Rice & Dal)'
                        : 'உணவு தலைப்பு',
                    hintStyle: TextStyle(
                        color: AppTheme.getTextGreyColor(theme.isDarkMode)),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descController,
                  style: TextStyle(
                      color: AppTheme.getTextDarkColor(theme.isDarkMode)),
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: lang.t('name') == 'Name'
                        ? 'Describe the food (ingredients, freshness, etc.)'
                        : 'உணவை விவரிக்கவும்',
                    hintStyle: TextStyle(
                        color: AppTheme.getTextGreyColor(theme.isDarkMode)),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14)),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.getBackgroundColor(theme.isDarkMode),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: AppTheme.getDividerColor(theme.isDarkMode)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedCategory,
                      isExpanded: true,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded,
                          color: AppTheme.textGrey),
                      items: _categories
                          .map((item) => DropdownMenuItem(
                                value: item,
                                child: Text(item,
                                    style: TextStyle(
                                        color: AppTheme.getTextDarkColor(
                                            theme.isDarkMode))),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedCategory = v!),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _qtyController,
                        keyboardType: TextInputType.number,
                        style: TextStyle(
                            color: AppTheme.getTextDarkColor(theme.isDarkMode)),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(
                              Icons.format_list_numbered_rounded,
                              color: AppTheme.primaryGreen),
                          hintText:
                              lang.t('name') == 'Name' ? 'Quantity' : 'அளவு',
                          hintStyle: TextStyle(
                              color:
                                  AppTheme.getTextGreyColor(theme.isDarkMode)),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: AppTheme.getBackgroundColor(theme.isDarkMode),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color:
                                  AppTheme.getDividerColor(theme.isDarkMode)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedUnit,
                            isExpanded: true,
                            icon: const Icon(Icons.keyboard_arrow_down_rounded,
                                color: AppTheme.textGrey),
                            items: _units
                                .map((item) => DropdownMenuItem(
                                      value: item,
                                      child: Text(item,
                                          style: TextStyle(
                                              color: AppTheme.getTextDarkColor(
                                                  theme.isDarkMode))),
                                    ))
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _selectedUnit = v!),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _SectionLabel(
                    lang.t('expires') == 'Expires:'
                        ? 'Pickup Details'
                        : 'பெற்றெடுக்கும் விவரங்கள்',
                    theme.isDarkMode),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.getBackgroundColor(theme.isDarkMode),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: AppTheme.getDividerColor(theme.isDarkMode)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedExpiry,
                      isExpanded: true,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded,
                          color: AppTheme.textGrey),
                      items: _expiries
                          .map((item) => DropdownMenuItem(
                                value: item,
                                child: Text(item,
                                    style: TextStyle(
                                        color: AppTheme.getTextDarkColor(
                                            theme.isDarkMode))),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedExpiry = v!),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _locationController,
                  style: TextStyle(
                    color: AppTheme.getTextDarkColor(theme.isDarkMode),
                  ),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.location_on_rounded,
                        color: AppTheme.primaryGreen),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.search,
                          color: AppTheme.textGrey, size: 20),
                      onPressed: () => setState(() {
                        _filteredAddresses = List.from(_mockAddresses);
                        _showLocationSearch = true;
                      }),
                    ),
                    hintText: lang.t('location') == 'Location'
                        ? 'Pickup Location / Address (Edit if needed)'
                        : 'பெற்றெடுக்கும் இடம் / முகவரி (தேவையானால் திருத்தவும்)',
                    hintStyle: TextStyle(
                      color: AppTheme.getTextGreyColor(theme.isDarkMode),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _contactController,
                  style: TextStyle(
                    color: AppTheme.getTextDarkColor(theme.isDarkMode),
                  ),
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.phone_rounded,
                        color: AppTheme.primaryGreen),
                    hintText: lang.t('location') == 'Location'
                        ? 'Contact Number (Mandatory)'
                        : 'தொடர்பு எண் (தேவையானது)',
                    hintStyle: TextStyle(
                      color: AppTheme.getTextGreyColor(theme.isDarkMode),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: _isUrgent
                        ? AppTheme.accentOrange.withOpacity(0.1)
                        : AppTheme.getCardColor(theme.isDarkMode),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: _isUrgent
                            ? AppTheme.accentOrange
                            : AppTheme.getDividerColor(theme.isDarkMode)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.flash_on_rounded,
                          color: AppTheme.accentOrange),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lang.t('urgent') == '⚡ URGENT'
                                  ? 'Mark as Urgent'
                                  : 'அவசரமாக குறியிடு',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color:
                                    AppTheme.getTextDarkColor(theme.isDarkMode),
                              ),
                            ),
                            Text(
                              lang.t('urgent') == '⚡ URGENT'
                                  ? 'Food expiring very soon'
                                  : 'உணவு விரைவில் காலாவது',
                              style: TextStyle(
                                  color: AppTheme.getTextGreyColor(
                                      theme.isDarkMode),
                                  fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _isUrgent,
                        onChanged: (v) => setState(() => _isUrgent = v),
                        activeColor: AppTheme.accentOrange,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _submit,
                    icon: const Icon(Icons.volunteer_activism_rounded),
                    label: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2.5),
                          )
                        : Text(
                            lang.t('donateFood') == 'DONATE FOOD'
                                ? 'Post Donation'
                                : 'நன்கொடையை பதிவிடுக',
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),

          // Location search bottom sheet
          if (_showLocationSearch)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.getCardColor(theme.isDarkMode),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 20,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.5,
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 8),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppTheme.getDividerColor(theme.isDarkMode),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: TextField(
                          controller: _locationSearchController,
                          autofocus: true,
                          onChanged: _onLocationSearchChanged,
                          style: TextStyle(
                              color:
                                  AppTheme.getTextDarkColor(theme.isDarkMode)),
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.search,
                                color: AppTheme.primaryGreen),
                            hintText: lang.t('nearMe') == 'Near Me'
                                ? 'Search address...'
                                : 'முகவரியைத் தேடுங்கள்...',
                            hintStyle: TextStyle(
                                color: AppTheme.getTextGreyColor(
                                    theme.isDarkMode)),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () => setState(() {
                                _showLocationSearch = false;
                                _locationSearchController.clear();
                                _filteredAddresses = [];
                              }),
                            ),
                            filled: true,
                            fillColor:
                                AppTheme.getBackgroundColor(theme.isDarkMode),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: _getCurrentLocation,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryGreen.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: _isGettingLocation
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppTheme.primaryGreen,
                                        ),
                                      )
                                    : const Icon(Icons.my_location_rounded,
                                        color: AppTheme.primaryGreen, size: 18),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      lang.t('nearMe') == 'Near Me'
                                          ? 'Use Current Location'
                                          : 'தற்போதைய இடத்தைப் பயன்படுத்து',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.primaryGreen,
                                      ),
                                    ),
                                    Text(
                                      _isGettingLocation
                                          ? (lang.t('nearMe') == 'Near Me'
                                              ? 'Getting address...'
                                              : 'முகவரி பெறுகிறது...')
                                          : (lang.t('nearMe') == 'Near Me'
                                              ? 'Get your current address'
                                              : 'உங்கள் தற்போதைய முகவரியைப் பெறுங்கள்'),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.textGrey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      InkWell(
                        onTap: _openGoogleMaps,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.map,
                                    color: Colors.blue, size: 18),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      lang.t('nearMe') == 'Near Me'
                                          ? 'Open in Google Maps'
                                          : 'Google Maps இல் திறக்கவும்',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: Colors.blue,
                                      ),
                                    ),
                                    Text(
                                      lang.t('nearMe') == 'Near Me'
                                          ? 'View your location on map'
                                          : 'வரைபடத்தில் உங்கள் இடத்தைக் காண்க',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.textGrey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shrinkWrap: true,
                          itemCount: _filteredAddresses.length,
                          itemBuilder: (context, index) => InkWell(
                            onTap: () =>
                                _selectAddress(_filteredAddresses[index]),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              child: Row(
                                children: [
                                  const Icon(Icons.location_on_outlined,
                                      color: AppTheme.textGrey, size: 18),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      _filteredAddresses[index],
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: AppTheme.getTextDarkColor(
                                            theme.isDarkMode),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _submit() async {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(lang.t('name') == 'Name'
              ? 'Please enter food title'
              : 'உணவு தலைப்பை உள்ளிடவும்'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (_contactController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(lang.t('name') == 'Name'
              ? 'Please enter contact number'
              : 'தொடர்பு எண்ணை உள்ளிடவும்'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (_contactController.text.trim().length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(lang.t('name') == 'Name'
              ? 'Please enter valid 10-digit contact number'
              : 'சரியான 10 இலக்க தொடர்பு எண்ணை உள்ளிடவும்'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    if (mounted) {
      final firestore = Provider.of<FirestoreService>(context, listen: false);
      final mockData = Provider.of<MockData>(context, listen: false);
      // Get current donor profile data
      String donorName = 'Anonymous Donor';
      String donorAvatar = 'AD';
      Map<String, dynamic> donorData = {};
      try {
        final donorDoc = await _firestore
            .collection('donorProfiles')
            .doc(_auth.currentUser!.uid)
            .get();
        if (donorDoc.exists) {
          donorData = donorDoc.data() as Map<String, dynamic>;
          donorName = donorData['donorName'] ?? 'Anonymous Donor';
          donorAvatar = donorName.isNotEmpty
              ? donorName
                  .trim()
                  .split(' ')
                  .where((part) => part.isNotEmpty)
                  .map((e) => e[0])
                  .take(2)
                  .join()
                  .toUpperCase()
              : 'AD';
        }
      } catch (e) {
        debugPrint('Error getting donor data: $e');
      }
      final newDonation = FoodDonation(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: _titleController.text,
        description: _descController.text,
        category: _selectedCategory,
        quantity: int.tryParse(_qtyController.text) ?? 1,
        unit: _selectedUnit,
        expiryDate: _selectedExpiry,
        location: _locationController.text.isEmpty
            ? 'Chennai, Tamil Nadu'
            : _locationController.text,
        donorName: donorName,
        donorAvatar: donorAvatar,
        imageUrl:
            'https://images.unsplash.com/photo-1498837167922-ddd27525d352?w=400',
        postedTime: DateTime.now(),
        isUrgent: _isUrgent,
        status: 'available',
        donorContactNumber: _contactController.text.trim(),
        donorUid: _auth.currentUser!.uid,
      );

      // Add to both Firestore and MockData for redundancy
      await firestore.addDonation(
          newDonation, _auth.currentUser!.uid, donorData);
      mockData.addDonation(newDonation);

      // Turn off loading indicator
      if (mounted) {
        setState(() => _isLoading = false);
      }

      // Create and add notification to MockData
      final notification = NotificationModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        icon: _isUrgent ? '⚡' : '🍽️',
        colorValue: _isUrgent
            ? AppTheme.accentOrange.value
            : AppTheme.primaryGreen.value,
        title: lang.t('newDonationPosted') ?? 'New Food Donation!',
        body:
            '${newDonation.donorName} donated ${newDonation.quantity} ${newDonation.unit} of ${newDonation.title} near ${newDonation.location}',
        time: DateTime.now(),
        isUnread: true,
      );
      mockData.addNotification(notification);

      // Show local notification
      await NotificationService().showNotification(
        title: notification.title,
        body: notification.body,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(lang.t('foodClaimed') ==
                    '✅ Food claimed! Donor will contact you shortly.'
                ? '🎉 Your donation is now live! Thank you!'
                : '🎉 உங்கள் நன்கொடை இப்போது செயல்படுகிறது! நன்றி!'),
            backgroundColor: AppTheme.primaryGreen,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 3),
          ),
        );
      }
      _titleController.clear();
      _descController.clear();
      _qtyController.clear();
      setState(() {
        _selectedCategory = 'Cooked Food';
        _selectedUnit = 'servings';
        _selectedExpiry = 'Today evening';
        _isUrgent = false;
        _selectedImage = null;
        _locationController.text = '';
      });
    }
  }
}

class _ImageOptionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ImageOptionBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final bool isDark;

  const _SectionLabel(this.text, this.isDark);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 16,
        color: AppTheme.getTextDarkColor(isDark),
      ),
    );
  }
}
