import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:async/async.dart';
import '../models/food_donation.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String collectionName = 'donations';
  static const String historyCollectionName = 'history';

  // Get user document from 'users' collection
  Future<DocumentSnapshot> getUser(String uid) async {
    try {
      return await _db.collection('users').doc(uid).get();
    } catch (e) {
      print('❌ [Firestore] Error fetching user: $e');
      rethrow;
    }
  }

  // Get donor profile from 'donorProfiles' collection
  Future<DocumentSnapshot> getDonorProfile(String uid) async {
    try {
      return await _db.collection('donorProfiles').doc(uid).get();
    } catch (e) {
      print('❌ [Firestore] Error fetching donor profile: $e');
      rethrow;
    }
  }

  // Get receiver profile from 'receiverProfiles' collection
  Future<DocumentSnapshot> getReceiverProfile(String uid) async {
    try {
      return await _db.collection('receiverProfiles').doc(uid).get();
    } catch (e) {
      print('❌ [Firestore] Error fetching receiver profile: $e');
      rethrow;
    }
  }

  // Stream for total donations made by a donor
  Stream<int> getDonorDonationCount(String donorUid) {
    return _db
        .collection(collectionName)
        .where('donorUid', isEqualTo: donorUid)
        .snapshots()
        .map((snapshot) => snapshot.size);
  }

  // Stream for total donations accepted by a receiver
  Stream<int> getReceiverAcceptedCount(String receiverUid) {
    return _db
        .collection(collectionName)
        .where('receiverUid', isEqualTo: receiverUid)
        .snapshots()
        .map((snapshot) => snapshot.size);
  }

  // Stream for total donations with a specific status
  Stream<int> getDonationCountByStatus(String status) {
    return _db
        .collection(collectionName)
        .where('status', isEqualTo: status)
        .snapshots()
        .map((snapshot) => snapshot.size);
  }

  // Stream for total meals shared (sum of all quantities)
  Stream<int> getTotalMeals() {
    return _db.collection(collectionName).snapshots().map((snapshot) {
      int total = 0;
      for (var doc in snapshot.docs) {
        total += (doc['quantity'] as num?)?.toInt() ?? 0;
      }
      return total;
    });
  }

  // Add a new donation to Firestore
  Future<void> addDonation(FoodDonation donation, String donorUid,
      Map<String, dynamic> donorData) async {
    try {
      print('🔥 [Firestore] Adding donation: ${donation.title}');
      await _db.collection(collectionName).doc(donation.id).set({
        'id': donation.id,
        'title': donation.title,
        'description': donation.description,
        'category': donation.category,
        'quantity': donation.quantity,
        'unit': donation.unit,
        'expiryDate': donation.expiryDate,
        'location': donation.location,
        'donorUid': donorUid,
        'donorName': donorData['donorName'] ?? donation.donorName,
        'donorAvatar': donation.donorAvatar,
        'donorPhone': donorData['contactNumber'] ?? '',
        'donorEmail': donorData['email'] ?? '',
        'donorOrganization': donorData['organizationName'] ?? '',
        'imageUrl': donation.imageUrl,
        'postedTime': donation.postedTime,
        'isUrgent': donation.isUrgent,
        'isBookmarked': donation.isBookmarked,
        'status': donation.status,
      });
      print('✅ [Firestore] Donation added successfully! ID: ${donation.id}');
    } catch (e) {
      print('❌ [Firestore] Error adding donation: $e');
      rethrow;
    }
  }

  // Delete a donation (only before accepted)
  Future<void> deleteDonation(String donationId) async {
    try {
      print('🗑️ [Firestore] Deleting donation $donationId');
      await _db.collection(collectionName).doc(donationId).delete();
      print('✅ [Firestore] Donation deleted successfully!');
    } catch (e) {
      print('❌ [Firestore] Error deleting donation: $e');
      rethrow;
    }
  }

  // Update a donation (only before accepted)
  Future<void> updateDonation(FoodDonation donation) async {
    try {
      print('✏️ [Firestore] Updating donation ${donation.id}');
      await _db.collection(collectionName).doc(donation.id).update({
        'title': donation.title,
        'description': donation.description,
        'category': donation.category,
        'quantity': donation.quantity,
        'unit': donation.unit,
        'expiryDate': donation.expiryDate,
        'location': donation.location,
        'isUrgent': donation.isUrgent,
      });
      print('✅ [Firestore] Donation updated successfully!');
    } catch (e) {
      print('❌ [Firestore] Error updating donation: $e');
      rethrow;
    }
  }

  // Get all donations with status = 'available'
  Stream<List<FoodDonation>> getAvailableDonations() {
    print('🔄 [Firestore] Fetching available donations');
    return _db
        .collection(collectionName)
        .where('status', isEqualTo: 'available')
        .snapshots()
        .map((snapshot) {
      print(
          '📥 [Firestore] Received ${snapshot.docs.length} available donations');
      final donations =
          snapshot.docs.map((doc) => _donationFromFirestore(doc)).toList();
      donations.sort((a, b) => b.postedTime.compareTo(a.postedTime));
      return donations;
    });
  }

  // Get all donations (for testing/history)
  Stream<List<FoodDonation>> getAllDonations() {
    return _db
        .collection(collectionName)
        .orderBy('postedTime', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => _donationFromFirestore(doc)).toList();
    });
  }

  // Get donations by donor uid
  Stream<List<FoodDonation>> getDonorDonations(String donorUid) {
    return _db
        .collection(collectionName)
        .where('donorUid', isEqualTo: donorUid)
        .where('status', whereIn: ['available', 'accepted'])
        .snapshots()
        .map((snapshot) {
          final donations =
              snapshot.docs.map((doc) => _donationFromFirestore(doc)).toList();
          // Sort in Dart instead of Firestore to avoid index requirements
          donations.sort((a, b) => b.postedTime.compareTo(a.postedTime));
          return donations;
        });
  }

  // Get donations accepted by a receiver uid
  Stream<List<FoodDonation>> getReceiverAcceptedDonations(String receiverUid) {
    return _db
        .collection(collectionName)
        .where('receiverUid', isEqualTo: receiverUid)
        .where('status', isEqualTo: 'accepted')
        .snapshots()
        .map((snapshot) {
      final donations =
          snapshot.docs.map((doc) => _donationFromFirestore(doc)).toList();
      donations.sort((a, b) => b.postedTime.compareTo(a.postedTime));
      return donations;
    });
  }

  // Get donations for receiver (available + their accepted)
  Stream<List<FoodDonation>> getReceiverDonations(String receiverUid) {
    // First, get available donations
    final availableStream = _db
        .collection(collectionName)
        .where('status', isEqualTo: 'available')
        .snapshots();

    // Second, get receiver's accepted donations
    final acceptedStream = _db
        .collection(collectionName)
        .where('receiverUid', isEqualTo: receiverUid)
        .where('status', isEqualTo: 'accepted')
        .snapshots();

    // Combine both streams
    return StreamGroup.merge([availableStream, acceptedStream])
        .asyncMap((_) async {
      // Wait for both queries to complete (a bit hacky but works for simple cases)
      // Alternatively, we can fetch both and combine
      final availableSnapshot = await _db
          .collection(collectionName)
          .where('status', isEqualTo: 'available')
          .get();
      final acceptedSnapshot = await _db
          .collection(collectionName)
          .where('receiverUid', isEqualTo: receiverUid)
          .where('status', isEqualTo: 'accepted')
          .get();

      final availableDonations = availableSnapshot.docs
          .map((doc) => _donationFromFirestore(doc))
          .toList();
      final acceptedDonations = acceptedSnapshot.docs
          .map((doc) => _donationFromFirestore(doc))
          .toList();

      // Combine and remove duplicates
      final combined = [...availableDonations, ...acceptedDonations];
      final uniqueIds = <String>{};
      final uniqueDonations = <FoodDonation>[];
      for (final donation in combined) {
        if (!uniqueIds.contains(donation.id)) {
          uniqueIds.add(donation.id);
          uniqueDonations.add(donation);
        }
      }
      // Sort by postedTime descending
      uniqueDonations.sort((a, b) => b.postedTime.compareTo(a.postedTime));
      return uniqueDonations;
    });
  }

  // Update donation status to accepted
  Future<void> acceptDonation(String donationId, String receiverUid,
      Map<String, dynamic> receiverData) async {
    try {
      print('🔄 [Firestore] Accepting donation $donationId');
      await _db.collection(collectionName).doc(donationId).update({
        'status': 'accepted',
        'receiverUid': receiverUid,
        'receiverName': receiverData['trustName'] ?? 'Unknown Receiver',
        'receiverTrustName': receiverData['trustName'] ?? '',
        'receiverContactPerson': receiverData['contactPersonName'] ?? '',
        'receiverPhone': receiverData['contactNumber'] ?? '',
        'receiverEmail': receiverData['email'] ?? '',
        'receiverAddress': receiverData['address'] ?? '',
        'acceptedAt': FieldValue.serverTimestamp(),
      });
      print('✅ [Firestore] Donation accepted successfully!');
    } catch (e) {
      print('❌ [Firestore] Error accepting donation: $e');
      rethrow;
    }
  }

  // Unaccept a donation (set status back to available)
  Future<void> unacceptDonation(String donationId) async {
    try {
      print('🔄 [Firestore] Unaccepting donation $donationId');
      await _db.collection(collectionName).doc(donationId).update({
        'status': 'available',
        'receiverUid': FieldValue.delete(),
        'receiverName': FieldValue.delete(),
        'receiverTrustName': FieldValue.delete(),
        'receiverContactPerson': FieldValue.delete(),
        'receiverPhone': FieldValue.delete(),
        'receiverEmail': FieldValue.delete(),
        'receiverAddress': FieldValue.delete(),
        'acceptedAt': FieldValue.delete(),
      });
      print('✅ [Firestore] Donation unaccepted successfully!');
    } catch (e) {
      print('❌ [Firestore] Error unaccepting donation: $e');
      rethrow;
    }
  }

  // Update donation status to collected and move to history
  Future<void> collectDonation(String donationId) async {
    try {
      print('🔄 [Firestore] Collecting donation $donationId');
      final donationDoc =
          await _db.collection(collectionName).doc(donationId).get();
      if (!donationDoc.exists) {
        print('⚠️ [Firestore] Donation not found');
        return;
      }

      final donationData = donationDoc.data() as Map<String, dynamic>;
      donationData['collectedAt'] = FieldValue.serverTimestamp();

      // Add to history
      await _db
          .collection(historyCollectionName)
          .doc(donationId)
          .set(donationData);

      // Delete from active donations
      await _db.collection(collectionName).doc(donationId).delete();

      print('✅ [Firestore] Donation collected and moved to history!');
    } catch (e) {
      print('❌ [Firestore] Error collecting donation: $e');
      rethrow;
    }
  }

  // Helper: Convert Firestore document to FoodDonation object
  FoodDonation _donationFromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FoodDonation(
      id: data['id'] ?? doc.id,
      title: data['title'] ?? 'Untitled Donation',
      description: data['description'] ?? '',
      category: data['category'] ?? 'Cooked Food',
      quantity: (data['quantity'] as num?)?.toInt() ?? 1,
      unit: data['unit'] ?? 'servings',
      expiryDate: data['expiryDate'] ?? 'Today evening',
      location: data['location'] ?? 'Unknown location',
      donorName: data['donorName'] ?? 'Anonymous Donor',
      donorAvatar: data['donorAvatar'] ?? 'AD',
      imageUrl: data['imageUrl'] ??
          'https://images.unsplash.com/photo-1498837167922-ddd27525d352?w=400',
      postedTime:
          (data['postedTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isUrgent: data['isUrgent'] as bool? ?? false,
      isBookmarked: data['isBookmarked'] as bool? ?? false,
      status: data['status'] ?? 'available',
      receiverName: data['receiverName'],
      receiverUid: data['receiverUid'],
      receiverTrustName: data['receiverTrustName'],
      receiverContactPerson: data['receiverContactPerson'],
      receiverPhone: data['receiverPhone'],
      receiverEmail: data['receiverEmail'],
      receiverAddress: data['receiverAddress'],
      donorUid: data['donorUid'] ?? '',
      donorContactNumber: data['donorPhone'] ?? 'N/A',
    );
  }
}
