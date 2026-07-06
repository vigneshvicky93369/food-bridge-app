import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'screens/splash_screen.dart';
import 'screens/register_page.dart';
import 'screens/login_page.dart';
import 'screens/donor_profile_form.dart';
import 'screens/receiver_profile_form.dart';
import 'screens/home_screen.dart';
import 'providers/theme_provider.dart';
import 'providers/language_provider.dart';
import 'data/mock_data.dart';
import 'services/notification_service.dart';
import 'services/firestore_service.dart';
import 'services/auth_service.dart';
import 'services/storage_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const FoodBridgeApp());
}

class FoodBridgeApp extends StatelessWidget {
  const FoodBridgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => MockData()),
        Provider(create: (_) => AuthService()),
        Provider(create: (_) => FirestoreService()),
        Provider(create: (_) => StorageService()),
      ],
      child: Consumer2<ThemeProvider, LanguageProvider>(
        builder: (context, themeProvider, languageProvider, child) {
          return MaterialApp(
            title: 'Food Bridge',
            debugShowCheckedModeBanner: false,
            theme: themeProvider.currentTheme,
            home: const AppInitializer(),
          );
        },
      ),
    );
  }
}

class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  bool _isInitialized = false;
  final AuthService _auth = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final languageProvider =
        Provider.of<LanguageProvider>(context, listen: false);
    await themeProvider.loadTheme();
    await languageProvider.loadLanguage();
    await NotificationService().initialize();
    setState(() => _isInitialized = true);
  }

  Future<Map<String, dynamic>> _getUserAndProfiles(User user) async {
    final userDoc = await _firestore.collection('users').doc(user.uid).get();
    final donorProfileDoc =
        await _firestore.collection('donorProfiles').doc(user.uid).get();
    final receiverProfileDoc =
        await _firestore.collection('receiverProfiles').doc(user.uid).get();

    return {
      'userData': userDoc.exists ? userDoc.data() : null,
      'hasDonorProfile': donorProfileDoc.exists,
      'hasReceiverProfile': receiverProfileDoc.exists,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            themeProvider.isDarkMode ? Brightness.light : Brightness.dark,
      ),
    );

    return StreamBuilder<User?>(
      stream: _auth.userStream,
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        // User not logged in
        if (authSnapshot.data == null) {
          return const LoginPage();
        }

        // User logged in - get user data and profiles
        return FutureBuilder<Map<String, dynamic>>(
          future: _getUserAndProfiles(authSnapshot.data!),
          builder: (context, dataSnapshot) {
            if (dataSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                  body: Center(child: CircularProgressIndicator()));
            }

            final userData =
                dataSnapshot.data?['userData'] as Map<String, dynamic>?;
            final hasDonorProfile =
                dataSnapshot.data?['hasDonorProfile'] as bool? ?? false;
            final hasReceiverProfile =
                dataSnapshot.data?['hasReceiverProfile'] as bool? ?? false;

            // If user document doesn't exist (but they are logged in, maybe old user), create it
            if (userData == null) {
              // Create basic user document
              _firestore.collection('users').doc(authSnapshot.data!.uid).set({
                'uid': authSnapshot.data!.uid,
                'email': authSnapshot.data!.email,
                'phoneNumber': authSnapshot.data!.phoneNumber,
                'activeRole': null,
                'createdAt': FieldValue.serverTimestamp(),
              });
              return const Scaffold(
                  body: Center(child: CircularProgressIndicator()));
            }

            // Check if user has any profiles
            if (!hasDonorProfile && !hasReceiverProfile) {
              // Let user choose which profile to create
              return Scaffold(
                appBar: AppBar(title: const Text('Choose Profile')),
                body: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Welcome!',
                          style: TextStyle(
                              fontSize: 28, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Choose which profile you want to create first:',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                        const SizedBox(height: 32),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                                builder: (_) => DonorProfileForm()),
                          ),
                          icon: const Icon(Icons.volunteer_activism),
                          label: const Text('Create Donor Profile'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4CAF50),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            textStyle: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                                builder: (_) => ReceiverProfileForm()),
                          ),
                          icon: const Icon(Icons.restaurant_menu),
                          label: const Text('Create Receiver Profile'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF7043),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            textStyle: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            // If user has at least one profile, go to home screen
            return const HomeScreen();
          },
        );
      },
    );
  }
}
