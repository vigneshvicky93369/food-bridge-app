import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';
import '../models/food_donation.dart';
import 'login_screen.dart';
import 'donor_profile_form.dart';
import 'receiver_profile_form.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/notification_service.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notificationsEnabled = true;
  final AuthService _auth = AuthService();
  final FirestoreService _firestore = FirestoreService();
  final FirebaseFirestore _firestoreInstance = FirebaseFirestore.instance;
  UserProfile? _currentUser;
  bool _isLoading = true;
  String? _currentUserName;
  String? _currentUserRole;
  Map<String, dynamic>? _donorProfile;
  Map<String, dynamic>? _receiverProfile;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    if (_auth.currentUser == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      return;
    }

    final uid = _auth.currentUser!.uid;
    print('🔍 [ProfileScreen] Current UID: $uid');

    try {
      // 1. Read users/{uid}
      print('📄 [ProfileScreen] Reading Firestore Collection: users');
      final userDoc =
          await _firestoreInstance.collection('users').doc(uid).get();
      print('✅ [ProfileScreen] Document users/$uid exists: ${userDoc.exists}');

      if (!userDoc.exists) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Document not found: users/$uid'),
                backgroundColor: Colors.red),
          );
        }
        return;
      }

      final userData = userDoc.data() as Map<String, dynamic>;
      print('📦 [ProfileScreen] Loaded user data: $userData');

      final String activeRole = userData['activeRole'] ?? 'donor';
      print('🎭 [ProfileScreen] Current Active Role: $activeRole');

      // 2. Load corresponding profile
      Map<String, dynamic>? donorProfile;
      Map<String, dynamic>? receiverProfile;

      // Check donor profile
      print('📄 [ProfileScreen] Reading Firestore Collection: donorProfiles');
      final donorDoc =
          await _firestoreInstance.collection('donorProfiles').doc(uid).get();
      print(
          '✅ [ProfileScreen] Document donorProfiles/$uid exists: ${donorDoc.exists}');
      if (donorDoc.exists) {
        donorProfile = donorDoc.data() as Map<String, dynamic>;
        print('📦 [ProfileScreen] Loaded donor profile: $donorProfile');
      }

      // Check receiver profile
      print(
          '📄 [ProfileScreen] Reading Firestore Collection: receiverProfiles');
      final receiverDoc = await _firestoreInstance
          .collection('receiverProfiles')
          .doc(uid)
          .get();
      print(
          '✅ [ProfileScreen] Document receiverProfiles/$uid exists: ${receiverDoc.exists}');
      if (receiverDoc.exists) {
        receiverProfile = receiverDoc.data() as Map<String, dynamic>;
        print('📦 [ProfileScreen] Loaded receiver profile: $receiverProfile');
      }

      // 3. Check if active role's profile exists
      Map<String, dynamic>? activeProfile;
      if (activeRole == 'donor') {
        activeProfile = donorProfile;
      } else {
        activeProfile = receiverProfile;
      }

      // 4. If active profile doesn't exist, navigate to creation form
      if (activeProfile == null) {
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => activeRole == 'donor'
                  ? const DonorProfileForm()
                  : const ReceiverProfileForm(),
            ),
          );
        }
        return;
      }

      // 5. Build user profile
      String name;
      String? orgOrTrust;
      String location;

      if (activeRole == 'donor') {
        name = donorProfile!['donorName'] ?? userData['fullName'] ?? 'User';
        orgOrTrust = donorProfile['organizationName'];
        location =
            '${donorProfile['city'] ?? ''}, ${donorProfile['state'] ?? ''}';
      } else {
        name = receiverProfile!['trustName'] ?? userData['fullName'] ?? 'User';
        location =
            '${receiverProfile['city'] ?? ''}, ${receiverProfile['state'] ?? ''}';
      }

      final String email = activeProfile['email'] ?? userData['email'] ?? '';
      final String phone =
          activeProfile['contactNumber'] ?? userData['phoneNumber'] ?? '';
      final String avatarInitials = name.isNotEmpty
          ? name
              .trim()
              .split(' ')
              .where((part) => part.isNotEmpty)
              .map((e) => e[0])
              .take(2)
              .join()
              .toUpperCase()
          : 'U';

      if (mounted) {
        setState(() {
          _currentUserName = name;
          _currentUserRole = activeRole;
          _donorProfile = donorProfile;
          _receiverProfile = receiverProfile;
          _currentUser = UserProfile(
            name: name,
            email: email,
            phone: phone,
            role: activeRole,
            avatarInitials: avatarInitials,
            donationCount: 0,
            receivedCount: 0,
            impactScore: 4.5,
            location: location,
          );
          _isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      print('❌ [ProfileScreen] Error loading user data: $e');
      print('❌ [ProfileScreen] Stack trace: $stackTrace');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final theme = Provider.of<ThemeProvider>(context);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.getBackgroundColor(theme.isDarkMode),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_currentUser == null) {
      return Scaffold(
        backgroundColor: AppTheme.getBackgroundColor(theme.isDarkMode),
        body: const Center(child: Text('No user data found')),
      );
    }

    final user = _currentUser!;
    return Scaffold(
      backgroundColor: AppTheme.getBackgroundColor(theme.isDarkMode),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor:
                theme.isDarkMode ? AppTheme.darkGreen : AppTheme.primaryGreen,
            automaticallyImplyLeading: false,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: theme.isDarkMode
                        ? const [AppTheme.darkGreen, Color(0xFF1B5E20)]
                        : const [AppTheme.primaryGreen, AppTheme.darkGreen],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 16),
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.white,
                          child: Text(user.avatarInitials,
                              style: const TextStyle(
                                  color: AppTheme.primaryGreen,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 26)),
                        ),
                        const SizedBox(height: 10),
                        Text(user.name,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 20)),
                        Text(user.location,
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 13)),
                      ]),
                ),
              ),
            ),
            title: Text(lang.t('profile'),
                style: const TextStyle(fontWeight: FontWeight.w800)),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined, color: Colors.white),
                onPressed: _showPersonalInfo,
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: _currentUserRole == 'donor' &&
                                  _auth.currentUser != null
                              ? StreamBuilder<int>(
                                  stream: _firestore.getDonorDonationCount(
                                      _auth.currentUser!.uid),
                                  builder: (context, snapshot) {
                                    final count = snapshot.data ?? 0;
                                    return _StatBox(
                                        '$count',
                                        lang.t('donations'),
                                        Icons.volunteer_activism_rounded,
                                        AppTheme.primaryGreen,
                                        theme.isDarkMode);
                                  })
                              : _StatBox(
                                  '${user.donationCount}',
                                  lang.t('donations'),
                                  Icons.volunteer_activism_rounded,
                                  AppTheme.primaryGreen,
                                  theme.isDarkMode)),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _currentUserRole == 'receiver' &&
                                  _auth.currentUser != null
                              ? StreamBuilder<int>(
                                  stream: _firestore.getReceiverAcceptedCount(
                                      _auth.currentUser!.uid),
                                  builder: (context, snapshot) {
                                    final count = snapshot.data ?? 0;
                                    return _StatBox(
                                        '$count',
                                        lang.t('received'),
                                        Icons.restaurant_menu_rounded,
                                        AppTheme.accentOrange,
                                        theme.isDarkMode);
                                  })
                              : _StatBox(
                                  '${user.receivedCount}',
                                  lang.t('received'),
                                  Icons.restaurant_menu_rounded,
                                  AppTheme.accentOrange,
                                  theme.isDarkMode)),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _StatBox(
                              '${user.impactScore}⭐',
                              lang.t('rating'),
                              Icons.star_rounded,
                              Colors.amber,
                              theme.isDarkMode)),
                    ]),
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGreen.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: AppTheme.primaryGreen.withOpacity(0.2)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.verified_rounded,
                            color: AppTheme.primaryGreen, size: 28),
                        const SizedBox(width: 12),
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(lang.t('changemaker'),
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                      color: AppTheme.getTextDarkColor(
                                          theme.isDarkMode))),
                              Text(
                                  '${lang.t('donorReceiver')} • ${lang.t('activeMember')}',
                                  style: TextStyle(
                                      color: AppTheme.getTextGreyColor(
                                          theme.isDarkMode),
                                      fontSize: 13)),
                            ]),
                      ]),
                    ),
                    const SizedBox(height: 24),
                    Text(lang.t('account'),
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color:
                                AppTheme.getTextGreyColor(theme.isDarkMode))),
                    const SizedBox(height: 10),
                    _ProfileMenuCard(items: [
                      _MenuItem(Icons.person_outline, lang.t('personalInfo'),
                          AppTheme.primaryGreen, _showPersonalInfo),
                      _MenuItem(Icons.location_on_outlined,
                          lang.t('myLocations'), Colors.blue, _showMyLocations),
                      _MenuItem(
                          Icons.history_rounded,
                          lang.t('donationHistory'),
                          Colors.orange,
                          _showDonationHistory),
                      _MenuItem(
                          Icons.bookmark_border_rounded,
                          lang.t('savedFood'),
                          AppTheme.accentOrange,
                          _showSavedFood),
                      _MenuItem(Icons.swap_horiz, 'Switch Account',
                          Colors.indigo, _showSwitchAccount),
                    ], isDark: theme.isDarkMode),
                    const SizedBox(height: 20),
                    Text(lang.t('preferences'),
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color:
                                AppTheme.getTextGreyColor(theme.isDarkMode))),
                    const SizedBox(height: 10),
                    _ProfileMenuCard(items: [
                      _MenuItem(
                          Icons.notifications_outlined,
                          lang.t('notifications'),
                          Colors.purple,
                          _showNotifications),
                      _MenuItem(Icons.language_outlined, lang.t('language'),
                          Colors.teal, _showLanguage),
                      _MenuItem(Icons.dark_mode_outlined, lang.t('appearance'),
                          Colors.indigo, _showAppearance),
                    ], isDark: theme.isDarkMode),
                    const SizedBox(height: 20),
                    Text(lang.t('more'),
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color:
                                AppTheme.getTextGreyColor(theme.isDarkMode))),
                    const SizedBox(height: 10),
                    _ProfileMenuCard(items: [
                      _MenuItem(
                          Icons.help_outline_rounded,
                          lang.t('helpSupport'),
                          Colors.green,
                          () => _showInfoDialog(
                              lang.t('helpSupport'),
                              'For help, contact us at:\nsupport@foodbridge.in\n\nWe\'ll respond within 24 hours.',
                              Icons.help_outline_rounded,
                              Colors.green)),
                      _MenuItem(
                          Icons.info_outline_rounded,
                          lang.t('aboutFoodBridge'),
                          AppTheme.primaryGreen,
                          () => _showInfoDialog(
                              lang.t('aboutFoodBridge'),
                              'Food Bridge v3.0.0\n\nConnecting Hearts, Ending Hunger.\n\nWe bridge the gap between food surplus and food scarcity across communities.',
                              Icons.info_outline_rounded,
                              AppTheme.primaryGreen)),
                      _MenuItem(
                          Icons.privacy_tip_outlined,
                          lang.t('privacyPolicy'),
                          Colors.grey,
                          () => _showInfoDialog(
                              lang.t('privacyPolicy'),
                              'Your data is safe with us. We never share personal information with third parties.\n\nAll location data is used only for matching donations near you.',
                              Icons.privacy_tip_outlined,
                              Colors.grey)),
                    ], isDark: theme.isDarkMode),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context)
                            .pushAndRemoveUntil(
                                MaterialPageRoute(
                                    builder: (_) => const LoginScreen()),
                                (_) => false),
                        icon:
                            const Icon(Icons.logout_rounded, color: Colors.red),
                        label: Text(lang.t('signOut'),
                            style: const TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.w700,
                                fontSize: 16)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.red, width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                        child: Text('Food Bridge v3.0.0',
                            style: TextStyle(
                                color:
                                    AppTheme.getTextGreyColor(theme.isDarkMode),
                                fontSize: 12))),
                    const SizedBox(height: 20),
                  ]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showSwitchAccount() async {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final theme = Provider.of<ThemeProvider>(context, listen: false);

    // Check which profiles are available
    final profiles = await _auth.checkAvailableProfiles();
    final hasDonor = profiles['donor'] ?? false;
    final hasReceiver = profiles['receiver'] ?? false;

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                  child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                          color: AppTheme.getDividerColor(theme.isDarkMode),
                          borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 20),
              Text('Switch Account',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: AppTheme.getTextDarkColor(theme.isDarkMode))),
              const SizedBox(height: 20),
              if (hasDonor)
                ListTile(
                  leading: const Icon(Icons.volunteer_activism,
                      color: AppTheme.primaryGreen),
                  title: const Text('Donor Account',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  trailing: _currentUserRole == 'donor'
                      ? const Icon(Icons.check_circle,
                          color: AppTheme.primaryGreen)
                      : null,
                  onTap: _currentUserRole == 'donor'
                      ? null
                      : () async {
                          await _auth.switchRole(UserRole.donor);
                          if (mounted) {
                            Navigator.pop(context);
                            setState(() {
                              _isLoading = true;
                            });
                            await _loadUserData();
                            // Refresh home screen by popping and pushing
                            if (mounted) {
                              Navigator.of(context)
                                  .popUntil((route) => route.isFirst);
                            }
                          }
                        },
                ),
              if (!hasDonor)
                ListTile(
                  leading: const Icon(Icons.add_circle_outline,
                      color: AppTheme.primaryGreen),
                  title: const Text('Create Donor Profile',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => DonorProfileForm()),
                    );
                  },
                ),
              if (hasDonor) const Divider(),
              if (hasReceiver)
                ListTile(
                  leading: const Icon(Icons.restaurant_menu,
                      color: AppTheme.accentOrange),
                  title: const Text('Receiver Account',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  trailing: _currentUserRole == 'receiver'
                      ? const Icon(Icons.check_circle,
                          color: AppTheme.primaryGreen)
                      : null,
                  onTap: _currentUserRole == 'receiver'
                      ? null
                      : () async {
                          await _auth.switchRole(UserRole.receiver);
                          if (mounted) {
                            Navigator.pop(context);
                            setState(() {
                              _isLoading = true;
                            });
                            await _loadUserData();
                            // Refresh home screen by popping and pushing
                            if (mounted) {
                              Navigator.of(context)
                                  .popUntil((route) => route.isFirst);
                            }
                          }
                        },
                ),
              if (!hasReceiver)
                ListTile(
                  leading: const Icon(Icons.add_circle_outline,
                      color: AppTheme.accentOrange),
                  title: const Text('Create Receiver Profile',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ReceiverProfileForm()),
                    );
                  },
                ),
              if (!hasDonor && !hasReceiver)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: Text('No account profiles found!')),
                ),
              const SizedBox(height: 20),
            ]),
      ),
    );
  }

  void _showInfoDialog(
      String title, String message, IconData icon, Color color) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final theme = Provider.of<ThemeProvider>(context, listen: false);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
        title: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Text(title,
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: AppTheme.getTextDarkColor(theme.isDarkMode))),
        ]),
        content: Text(message,
            style:
                TextStyle(color: AppTheme.getTextGreyColor(theme.isDarkMode))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.t('close'),
                style: const TextStyle(
                    color: AppTheme.primaryGreen, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Future<void> _viewCertificate(String url) async {
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _showPersonalInfo() async {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final theme = Provider.of<ThemeProvider>(context, listen: false);

    // Get profile data
    final isDonor = _currentUserRole == 'donor';
    final profileData = isDonor ? _donorProfile : _receiverProfile;
    final userData = _currentUser;

    // Controllers
    final TextEditingController nameController;
    final TextEditingController contactController;
    final TextEditingController emailController;
    final TextEditingController addressController;
    final TextEditingController cityController;
    final TextEditingController stateController;
    final TextEditingController pincodeController;
    TextEditingController? orgOrTrustController;

    if (isDonor) {
      nameController = TextEditingController(
          text: profileData?['donorName'] ?? userData?.name ?? '');
      contactController = TextEditingController(
          text: profileData?['contactNumber'] ?? userData?.phone ?? '');
      emailController = TextEditingController(
          text: profileData?['email'] ?? userData?.email ?? '');
      orgOrTrustController =
          TextEditingController(text: profileData?['organizationName'] ?? '');
      addressController =
          TextEditingController(text: profileData?['address'] ?? '');
      cityController = TextEditingController(text: profileData?['city'] ?? '');
      stateController =
          TextEditingController(text: profileData?['state'] ?? '');
      pincodeController =
          TextEditingController(text: profileData?['pincode'] ?? '');
    } else {
      nameController = TextEditingController(
          text: profileData?['trustName'] ?? userData?.name ?? '');
      contactController = TextEditingController(
          text: profileData?['contactNumber'] ?? userData?.phone ?? '');
      emailController = TextEditingController(
          text: profileData?['email'] ?? userData?.email ?? '');
      addressController =
          TextEditingController(text: profileData?['address'] ?? '');
      cityController = TextEditingController(text: profileData?['city'] ?? '');
      stateController =
          TextEditingController(text: profileData?['state'] ?? '');
      pincodeController =
          TextEditingController(text: profileData?['pincode'] ?? '');
    }

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
      builder: (_) => StatefulBuilder(
        builder: (context, setStateModal) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            left: 24,
            right: 24,
            top: 24,
          ),
          child: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                      child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                              color: AppTheme.getDividerColor(theme.isDarkMode),
                              borderRadius: BorderRadius.circular(2)))),
                  const SizedBox(height: 20),
                  Text(lang.t('personalInfo'),
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: AppTheme.getTextDarkColor(theme.isDarkMode))),
                  const SizedBox(height: 20),

                  // Name / Trust Name
                  TextField(
                    controller: nameController,
                    style: TextStyle(
                        color: AppTheme.getTextDarkColor(theme.isDarkMode)),
                    decoration: InputDecoration(
                      labelText: isDonor ? 'Donor Name' : 'Trust Name',
                      prefixIcon: const Icon(Icons.person_rounded,
                          color: AppTheme.primaryGreen),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Contact Number
                  TextField(
                    controller: contactController,
                    keyboardType: TextInputType.phone,
                    style: TextStyle(
                        color: AppTheme.getTextDarkColor(theme.isDarkMode)),
                    decoration: InputDecoration(
                      labelText: 'Contact Number',
                      prefixIcon:
                          const Icon(Icons.phone_rounded, color: Colors.blue),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Email Address
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: TextStyle(
                        color: AppTheme.getTextDarkColor(theme.isDarkMode)),
                    decoration: InputDecoration(
                      labelText: 'Email Address',
                      prefixIcon:
                          const Icon(Icons.email_rounded, color: Colors.purple),
                      border: const OutlineInputBorder(),
                    ),
                    readOnly: true,
                  ),
                  const SizedBox(height: 16),

                  // Organization / Optional fields
                  if (isDonor && orgOrTrustController != null)
                    Column(
                      children: [
                        TextField(
                          controller: orgOrTrustController,
                          style: TextStyle(
                              color:
                                  AppTheme.getTextDarkColor(theme.isDarkMode)),
                          decoration: InputDecoration(
                            labelText: 'Organization Name (Optional)',
                            prefixIcon: const Icon(Icons.business_rounded,
                                color: Colors.orange),
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),

                  // Address
                  TextField(
                    controller: addressController,
                    style: TextStyle(
                        color: AppTheme.getTextDarkColor(theme.isDarkMode)),
                    decoration: InputDecoration(
                      labelText: 'Address',
                      prefixIcon: const Icon(Icons.location_on_rounded,
                          color: Colors.teal),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: cityController,
                          style: TextStyle(
                              color:
                                  AppTheme.getTextDarkColor(theme.isDarkMode)),
                          decoration: InputDecoration(
                            labelText: 'City',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: stateController,
                          style: TextStyle(
                              color:
                                  AppTheme.getTextDarkColor(theme.isDarkMode)),
                          decoration: InputDecoration(
                            labelText: 'State',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Pincode
                  TextField(
                    controller: pincodeController,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                        color: AppTheme.getTextDarkColor(theme.isDarkMode)),
                    decoration: InputDecoration(
                      labelText: 'Pincode',
                      prefixIcon: const Icon(Icons.local_post_office_rounded,
                          color: Colors.red),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Certificate View
                  if ((isDonor &&
                          profileData?['fssaiCertificateUrl'] != null) ||
                      (!isDonor &&
                          profileData?['trustDeedCertificateUrl'] != null))
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            isDonor
                                ? 'FSSAI Certificate'
                                : 'Trust Deed Certificate',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppTheme.getTextDarkColor(
                                    theme.isDarkMode))),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          onPressed: () => _viewCertificate(isDonor
                              ? profileData!['fssaiCertificateUrl']
                              : profileData!['trustDeedCertificateUrl']),
                          icon: const Icon(Icons.picture_as_pdf),
                          label: const Text('View Certificate'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDonor
                                ? AppTheme.primaryGreen
                                : AppTheme.accentOrange,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        // Update Firestore
                        try {
                          if (isDonor) {
                            await _firestoreInstance
                                .collection('donorProfiles')
                                .doc(_auth.currentUser!.uid)
                                .update({
                              'donorName': nameController.text,
                              'contactNumber': contactController.text,
                              'email': emailController.text,
                              'organizationName':
                                  orgOrTrustController?.text ?? '',
                              'address': addressController.text,
                              'city': cityController.text,
                              'state': stateController.text,
                              'pincode': pincodeController.text,
                            });
                          } else {
                            await _firestoreInstance
                                .collection('receiverProfiles')
                                .doc(_auth.currentUser!.uid)
                                .update({
                              'trustName': nameController.text,
                              'contactNumber': contactController.text,
                              'email': emailController.text,
                              'address': addressController.text,
                              'city': cityController.text,
                              'state': stateController.text,
                              'pincode': pincodeController.text,
                            });
                          }

                          // Refresh local data
                          await _loadUserData();

                          if (mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Profile updated!'),
                                  backgroundColor: AppTheme.primaryGreen),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text('Error updating profile: $e'),
                                  backgroundColor: Colors.red),
                            );
                          }
                        }
                      },
                      child: Text(lang.t('save'),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(height: 12),
                ]),
          ),
        ),
      ),
    );
  }

  void _showMyLocations() {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final theme = Provider.of<ThemeProvider>(context, listen: false);
    final homeController =
        TextEditingController(text: 'Anna Nagar, Chennai - 600040');
    final workController =
        TextEditingController(text: 'T. Nagar, Chennai - 600017');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
      builder: (_) => StatefulBuilder(
        builder: (context, setStateModal) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            left: 24,
            right: 24,
            top: 24,
          ),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                    child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                            color: AppTheme.getDividerColor(theme.isDarkMode),
                            borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 20),
                Text(lang.t('myLocations'),
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: AppTheme.getTextDarkColor(theme.isDarkMode))),
                const SizedBox(height: 16),
                TextField(
                  controller: homeController,
                  style: TextStyle(
                      color: AppTheme.getTextDarkColor(theme.isDarkMode)),
                  decoration: const InputDecoration(
                    labelText: '🏠 Home',
                    prefixIcon: Icon(Icons.home_rounded, color: Colors.blue),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: workController,
                  style: TextStyle(
                      color: AppTheme.getTextDarkColor(theme.isDarkMode)),
                  decoration: const InputDecoration(
                    labelText: '🏢 Work',
                    prefixIcon: Icon(Icons.work_rounded, color: Colors.blue),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Locations saved!'),
                            backgroundColor: AppTheme.primaryGreen),
                      );
                    },
                    child: Text(lang.t('save'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(height: 12),
              ]),
        ),
      ),
    );
  }

  void _showDonationHistory() {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final theme = Provider.of<ThemeProvider>(context, listen: false);
    final user = MockData.currentUser;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setStateModal) => Consumer<MockData>(
          builder: (ctx, mockData, child) {
            final donations = mockData.allDonations
                .where((d) => d.donorName == user.name)
                .toList();
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.6,
              maxChildSize: 0.9,
              builder: (_, controller) => Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                        child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                                color:
                                    AppTheme.getDividerColor(theme.isDarkMode),
                                borderRadius: BorderRadius.circular(2)))),
                    const SizedBox(height: 20),
                    Text(lang.t('donationHistory'),
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            color:
                                AppTheme.getTextDarkColor(theme.isDarkMode))),
                    const SizedBox(height: 16),
                    Expanded(
                      child: donations.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text('🍽️',
                                      style: TextStyle(fontSize: 48)),
                                  const SizedBox(height: 12),
                                  Text('No donations yet!',
                                      style: TextStyle(
                                          color: AppTheme.getTextGreyColor(
                                              theme.isDarkMode),
                                          fontSize: 16)),
                                ],
                              ),
                            )
                          : ListView.separated(
                              controller: controller,
                              itemCount: donations.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final d = donations[i];
                                Color statusColor;
                                String statusText;
                                if (d.status == 'available') {
                                  statusColor = AppTheme.primaryGreen;
                                  statusText = 'Available';
                                } else if (d.status == 'accepted') {
                                  statusColor = Colors.orange;
                                  statusText = 'Accepted';
                                } else {
                                  statusColor = Colors.blue;
                                  statusText = 'Collected';
                                }
                                return Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppTheme.getBackgroundColor(
                                        theme.isDarkMode),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                        color: AppTheme.getDividerColor(
                                            theme.isDarkMode)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 12,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.start,
                                        children: [
                                          Text(d.donorAvatar,
                                              style: const TextStyle(
                                                  fontSize: 28)),
                                          Wrap(
                                            direction: Axis.vertical,
                                            spacing: 4,
                                            children: [
                                              Text(d.title,
                                                  style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 14,
                                                      color: AppTheme
                                                          .getTextDarkColor(theme
                                                              .isDarkMode))),
                                              Text(d.location,
                                                  style: TextStyle(
                                                      color: AppTheme
                                                          .getTextGreyColor(
                                                              theme.isDarkMode),
                                                      fontSize: 12)),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: statusColor.withOpacity(0.1),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(statusText,
                                            style: TextStyle(
                                                color: statusColor,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600)),
                                      ),
                                      if (d.status == 'accepted' &&
                                          d.receiverName != null)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 8),
                                          child: Text(
                                              'Accepted by: ${d.receiverName}',
                                              style: TextStyle(
                                                  color:
                                                      AppTheme.getTextGreyColor(
                                                          theme.isDarkMode),
                                                  fontSize: 12)),
                                        ),
                                      if (d.status == 'accepted')
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 12),
                                          child: SizedBox(
                                            width: double.infinity,
                                            height: 44,
                                            child: ElevatedButton(
                                              onPressed: () async {
                                                final firestore = Provider.of<
                                                        FirestoreService>(ctx,
                                                    listen: false);
                                                final confirm =
                                                    await showDialog<bool>(
                                                  context: ctx,
                                                  builder: (_) => AlertDialog(
                                                    shape:
                                                        RoundedRectangleBorder(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        20)),
                                                    backgroundColor:
                                                        AppTheme.getCardColor(
                                                            theme.isDarkMode),
                                                    title: Text(
                                                        'Mark as Collected 🎉',
                                                        style: TextStyle(
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            color: AppTheme
                                                                .getTextDarkColor(
                                                                    theme
                                                                        .isDarkMode))),
                                                    content: Text(
                                                        'Confirm that "${d.title}" has been collected by ${d.receiverName}?',
                                                        style: TextStyle(
                                                            color: AppTheme
                                                                .getTextGreyColor(
                                                                    theme
                                                                        .isDarkMode))),
                                                    actions: [
                                                      TextButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                  ctx, false),
                                                          child: Text(
                                                              lang.t('cancel'),
                                                              style: TextStyle(
                                                                  color: AppTheme
                                                                      .getTextGreyColor(
                                                                          theme
                                                                              .isDarkMode)))),
                                                      ElevatedButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                  ctx, true),
                                                          child: const Text(
                                                              'Confirm',
                                                              style: TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700))),
                                                    ],
                                                  ),
                                                );
                                                if (confirm == true) {
                                                  await firestore
                                                      .collectDonation(d.id);
                                                  mockData
                                                      .markAsCollected(d.id);
                                                  final notification =
                                                      NotificationModel(
                                                    id: DateTime.now()
                                                        .millisecondsSinceEpoch
                                                        .toString(),
                                                    icon: '🎉',
                                                    colorValue:
                                                        Colors.amber.value,
                                                    title: 'Food Collected!',
                                                    body:
                                                        '${d.donorName} marked "${d.title}" as collected!',
                                                    time: DateTime.now(),
                                                    isUnread: true,
                                                  );
                                                  mockData.addNotification(
                                                      notification);
                                                  await NotificationService()
                                                      .showNotification(
                                                    title: notification.title,
                                                    body: notification.body,
                                                  );
                                                }
                                              },
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.amber,
                                                foregroundColor: Colors.black,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 10),
                                                shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10)),
                                              ),
                                              child: const Text('Collect',
                                                  style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: Colors.black)),
                                            ),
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
              ),
            );
          },
        ),
      ),
    );
  }

  void _showSavedFood() {
    final mockData = Provider.of<MockData>(context, listen: false);
    final saved =
        mockData.allDonations.where((d) => d.isUrgent).take(3).toList();
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final theme = Provider.of<ThemeProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                  child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                          color: AppTheme.getDividerColor(theme.isDarkMode),
                          borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 20),
              Text(lang.t('savedFood'),
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: AppTheme.getTextDarkColor(theme.isDarkMode))),
              const SizedBox(height: 16),
              ...saved.map((d) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.getBackgroundColor(theme.isDarkMode),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: AppTheme.getDividerColor(theme.isDarkMode)),
                      ),
                      child: Row(children: [
                        Text(d.donorAvatar,
                            style: const TextStyle(fontSize: 26)),
                        const SizedBox(width: 12),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(d.title,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.getTextDarkColor(
                                          theme.isDarkMode))),
                              Text(d.location,
                                  style: TextStyle(
                                      color: AppTheme.getTextGreyColor(
                                          theme.isDarkMode),
                                      fontSize: 12)),
                            ])),
                        const Icon(Icons.bookmark_rounded,
                            color: AppTheme.accentOrange),
                      ]),
                    ),
                  )),
              const SizedBox(height: 12),
            ]),
      ),
    );
  }

  void _showNotifications() {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final theme = Provider.of<ThemeProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setStateModal) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                    child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                            color: AppTheme.getDividerColor(theme.isDarkMode),
                            borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 20),
                Text(lang.t('notifications'),
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: AppTheme.getTextDarkColor(theme.isDarkMode))),
                const SizedBox(height: 16),
                _SwitchTile(
                    lang.t('pushNotifications'),
                    lang.t('newFoodNearYou'),
                    Icons.notifications_rounded,
                    Colors.purple,
                    _notificationsEnabled, (v) {
                  setStateModal(() => _notificationsEnabled = v);
                  setState(() => _notificationsEnabled = v);
                }, theme.isDarkMode),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48)),
                  child: Text(lang.t('save'),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 12),
              ]),
        ),
      ),
    );
  }

  void _showLanguage() {
    final langs = [
      'English',
      'தமிழ் (Tamil)',
      'हिन्दी (Hindi)',
      'తెలుగు (Telugu)',
      'മലയാളം (Malayalam)'
    ];
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final theme = Provider.of<ThemeProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setStateModal) => DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (ctx, scrollController) => Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                      child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                              color: AppTheme.getDividerColor(theme.isDarkMode),
                              borderRadius: BorderRadius.circular(2)))),
                  const SizedBox(height: 20),
                  Text(lang.t('language'),
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: AppTheme.getTextDarkColor(theme.isDarkMode))),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      shrinkWrap: true,
                      itemCount: langs.length,
                      itemBuilder: (ctx, i) {
                        final language = langs[i];
                        return InkWell(
                          onTap: () {
                            setStateModal(() {});
                            lang.setLanguage(language);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(children: [
                              const Icon(Icons.language_outlined,
                                  color: Colors.teal),
                              const SizedBox(width: 14),
                              Expanded(
                                  child: Text(language,
                                      style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500,
                                          color: AppTheme.getTextDarkColor(
                                              theme.isDarkMode)))),
                              if (lang.currentLanguage == language)
                                const Icon(Icons.check_circle_rounded,
                                    color: AppTheme.primaryGreen),
                            ]),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48)),
                    child: Text(lang.t('confirm'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 12),
                ]),
          ),
        ),
      ),
    );
  }

  void _showAppMode() {
    final modes = [
      'Donor Only',
      'Receiver Only',
    ];
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final theme = Provider.of<ThemeProvider>(context, listen: false);
    final mockData = Provider.of<MockData>(context, listen: false);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setStateModal) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                    child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                            color: AppTheme.getDividerColor(theme.isDarkMode),
                            borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 20),
                Text('App Mode',
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: AppTheme.getTextDarkColor(theme.isDarkMode))),
                const SizedBox(height: 16),
                ...modes.map((mode) {
                  String currentModeText;
                  if (mockData.appMode == 'donor') {
                    currentModeText = 'Donor Only';
                  } else {
                    currentModeText = 'Receiver Only';
                  }
                  return InkWell(
                    onTap: () {
                      setStateModal(() {});
                      if (mode == 'Donor Only') {
                        mockData.setAppMode('donor');
                      } else {
                        mockData.setAppMode('receiver');
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(children: [
                        Icon(
                          mode == 'Donor Only'
                              ? Icons.volunteer_activism_rounded
                              : Icons.restaurant_menu_rounded,
                          color: mode == 'Donor Only'
                              ? AppTheme.primaryGreen
                              : AppTheme.accentOrange,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                            child: Text(mode,
                                style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.getTextDarkColor(
                                        theme.isDarkMode)))),
                        if (currentModeText == mode)
                          const Icon(Icons.check_circle_rounded,
                              color: AppTheme.primaryGreen),
                      ]),
                    ),
                  );
                }),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48)),
                  child: Text(lang.t('confirm'),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 12),
              ]),
        ),
      ),
    );
  }

  void _showAppearance() {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final theme = Provider.of<ThemeProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      backgroundColor: AppTheme.getCardColor(theme.isDarkMode),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setStateModal) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                    child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                            color: AppTheme.getDividerColor(theme.isDarkMode),
                            borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 20),
                Text(lang.t('appearance'),
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: AppTheme.getTextDarkColor(theme.isDarkMode))),
                const SizedBox(height: 16),
                _SwitchTile(
                    lang.t('darkMode'),
                    lang.t('switchToDarkTheme'),
                    Icons.dark_mode_outlined,
                    Colors.indigo,
                    theme.isDarkMode, (v) {
                  setStateModal(() {});
                  theme.toggleTheme(v);
                }, theme.isDarkMode),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48)),
                  child: Text(lang.t('done'),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 12),
              ]),
        ),
      ),
    );
  }

  void _switchUser() {
    final mockData = Provider.of<MockData>(context, listen: false);
    mockData.switchToNextUser();
    final newUser = MockData.currentUser;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Switched to ${newUser.name}!'),
        backgroundColor: AppTheme.primaryGreen,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool isDark;
  const _InfoRow(this.icon, this.label, this.value, this.color, this.isDark);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 14),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: TextStyle(
                  color: AppTheme.getTextGreyColor(isDark), fontSize: 11)),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: AppTheme.getTextDarkColor(isDark))),
        ]),
      ]),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool isDark;
  const _SwitchTile(this.title, this.subtitle, this.icon, this.color,
      this.value, this.onChanged, this.isDark);
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: color, size: 20),
      ),
      const SizedBox(width: 14),
      Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: AppTheme.getTextDarkColor(isDark))),
        Text(subtitle,
            style: TextStyle(
                color: AppTheme.getTextGreyColor(isDark), fontSize: 12)),
      ])),
      Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: AppTheme.primaryGreen),
    ]);
  }
}

class _StatBox extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  final bool isDark;
  const _StatBox(this.value, this.label, this.icon, this.color, this.isDark);
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: AppTheme.getCardColor(isDark),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)
        ],
      ),
      child: Column(children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 6),
        Text(value,
            style: TextStyle(
                fontWeight: FontWeight.w900, fontSize: 16, color: color)),
        Text(label,
            style: TextStyle(
                color: AppTheme.getTextGreyColor(isDark), fontSize: 11)),
      ]),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _MenuItem(this.icon, this.label, this.color, this.onTap);
}

class _ProfileMenuCard extends StatelessWidget {
  final List<_MenuItem> items;
  final bool isDark;
  const _ProfileMenuCard({required this.items, required this.isDark});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.getCardColor(isDark),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)
        ],
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          return Column(children: [
            InkWell(
              onTap: item.onTap,
              borderRadius: BorderRadius.vertical(
                top: i == 0 ? const Radius.circular(18) : Radius.zero,
                bottom: i == items.length - 1
                    ? const Radius.circular(18)
                    : Radius.zero,
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        color: item.color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10)),
                    child: Icon(item.icon, color: item.color, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Text(item.label,
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: AppTheme.getTextDarkColor(isDark)))),
                  Icon(Icons.chevron_right_rounded,
                      color: AppTheme.getTextGreyColor(isDark)),
                ]),
              ),
            ),
            if (i < items.length - 1)
              Divider(
                  height: 1,
                  thickness: 1,
                  color: AppTheme.getDividerColor(isDark),
                  indent: 60),
          ]);
        }).toList(),
      ),
    );
  }
}
