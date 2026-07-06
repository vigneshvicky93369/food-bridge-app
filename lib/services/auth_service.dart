import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { donor, receiver }

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Get current user stream
  Stream<User?> get userStream => _auth.authStateChanges();

  // Helper to get user-friendly error message
  String getErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered!';
      case 'invalid-email':
        return 'Please enter a valid email address!';
      case 'operation-not-allowed':
        return 'Operation not allowed!';
      case 'weak-password':
        return 'Password is too weak!';
      case 'user-disabled':
        return 'This user has been disabled!';
      case 'user-not-found':
        return 'No user found with this email!';
      case 'wrong-password':
        return 'Incorrect password!';
      default:
        return e.message ?? 'An error occurred!';
    }
  }

  // Register user - no role selection during registration
  Future<void> registerWithEmailAndPassword({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
  }) async {
    try {
      UserCredential credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      // Save user to Firestore - activeRole will be set later when they create a profile
      await _firestore.collection('users').doc(credential.user!.uid).set({
        'uid': credential.user!.uid,
        'fullName': fullName,
        'email': email.trim(),
        'phoneNumber': phoneNumber,
        'activeRole': null,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseAuthException catch (e) {
      throw getErrorMessage(e);
    } catch (e) {
      throw 'Registration failed: $e';
    }
  }

  // Login user
  Future<void> loginWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
    } on FirebaseAuthException catch (e) {
      throw getErrorMessage(e);
    } catch (e) {
      throw 'Login failed: $e';
    }
  }

  // Logout user
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw getErrorMessage(e);
    } catch (e) {
      throw 'Failed to send reset email: $e';
    }
  }

  // Get user active role
  Future<UserRole?> getUserRole() async {
    if (_auth.currentUser == null) return null;
    try {
      DocumentSnapshot doc =
          await _firestore.collection('users').doc(_auth.currentUser!.uid).get();
      String? role = doc['activeRole'];
      if (role == 'donor') return UserRole.donor;
      if (role == 'receiver') return UserRole.receiver;
      return null;
    } catch (e) {
      return null;
    }
  }

  // Switch user role
  Future<void> switchRole(UserRole newRole) async {
    if (_auth.currentUser == null) return;
    await _firestore.collection('users').doc(_auth.currentUser!.uid).update({
      'activeRole': newRole == UserRole.donor ? 'donor' : 'receiver',
    });
  }

  // Check if user has donor profile
  Future<bool> hasDonorProfile() async {
    if (_auth.currentUser == null) return false;
    try {
      final doc = await _firestore.collection('donorProfiles').doc(_auth.currentUser!.uid).get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  // Check if user has receiver profile
  Future<bool> hasReceiverProfile() async {
    if (_auth.currentUser == null) return false;
    try {
      final doc = await _firestore.collection('receiverProfiles').doc(_auth.currentUser!.uid).get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  // Check available profiles
  Future<Map<String, bool>> checkAvailableProfiles() async {
    final hasDonor = await hasDonorProfile();
    final hasReceiver = await hasReceiverProfile();
    return {'donor': hasDonor, 'receiver': hasReceiver};
  }
}