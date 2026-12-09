import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/category.dart';
import '../models/kost_model.dart';
import 'chat_encryption_service.dart';

class FirebaseService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  Future<List<Kost>> getAllKosts() async {
    try {
      final snapshot = await _firestore.collection('kosts').get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return _mapToKost(doc.id, data);
      }).toList();
    } catch (e) {
      print('Error getting kosts: $e');
      return [];
    }
  }

  Future<String?> addKost(Kost kost) async {
    try {
      final data = _kostToMap(kost);
      if (kost.id.isEmpty) {
        final docRef = await _firestore.collection('kosts').add(data);
        return docRef.id;
      } else {
        await _firestore.collection('kosts').doc(kost.id).set(data);
        return kost.id;
      }
    } catch (e) {
      print('Error adding kost: $e');
      return null;
    }
  }

  Future<bool> updateKost(Kost kost) async {
    try {
      await _firestore.collection('kosts').doc(kost.id).update(_kostToMap(kost));
      return true;
    } catch (e) {
      print('Error updating kost: $e');
      return false;
    }
  }

  Future<bool> deleteKost(String id) async {
    try {
      await _firestore.collection('kosts').doc(id).delete();
      return true;
    } catch (e) {
      print('Error deleting kost: $e');
      return false;
    }
  }

  Stream<List<Kost>> getKostsStream() {
    return _firestore.collection('kosts').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => _mapToKost(doc.id, doc.data())).toList();
    });
  }

  Future<List<Category>> getCategories() async {
    try {
      final snapshot = await _firestore.collection('categories').get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Category(
          id: doc.id,
          name: data['name'] ?? '',
          iconName: data['iconName'] ?? 'home',
        );
      }).toList();
    } catch (e) {
      print('Error getting categories: $e');
      return [];
    }
  }

  Future<String?> submitBooking({
    required String kostId,
    required String kostName,
    required String seekerId,
    required String seekerName,
    required String seekerEmail,
    required String ownerId,
    required dynamic price,
    String kostImageUrl = '',
    String seekerGender = '',
    String seekerMarriageStatus = '',
    String occupantsCount = '',
    String durationMonths = '',
    String startDate = '',
  }) async {
    try {
      final docRef = await _firestore.collection('bookings').add({
        'kostId': kostId,
        'kostName': kostName,
        'seekerId': seekerId,
        'seekerName': seekerName,
        'seekerEmail': seekerEmail,
        'seekerGender': seekerGender,
        'seekerMarriageStatus': seekerMarriageStatus,
        'occupantsCount': occupantsCount,
        'durationMonths': durationMonths,
        'startDate': startDate,
        'ownerId': ownerId,
        'price': price,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return docRef.id;
    } catch (e) {
      print('Error submitting booking: $e');
      return null;
    }
  }

  Stream<QuerySnapshot> getBookingsStream() {
    return _firestore
        .collection('bookings')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<bool> updateBookingStatus(String bookingId, String status) async {
    try {
      await _firestore.collection('bookings').doc(bookingId).update({
        'status': status,
      });
      return true;
    } catch (e) {
      print('Error updating booking status: $e');
      return false;
    }
  }

  Future<bool> approveBooking(String bookingId, String kostId) async {
    try {
      await _firestore.runTransaction((tx) async {
        final bookingRef = _firestore.collection('bookings').doc(bookingId);
        final bookingSnap = await tx.get(bookingRef);

        DocumentSnapshot? kostSnap;
        DocumentReference? kostRef;
        if (kostId.isNotEmpty) {
          kostRef = _firestore.collection('kosts').doc(kostId);
          kostSnap = await tx.get(kostRef);
        }

        if (!bookingSnap.exists || bookingSnap.data() == null) {
          throw Exception('Pengajuan tidak ditemukan.');
        }

        final bookingData = bookingSnap.data() as Map<String, dynamic>;
        if (bookingData['status'] != 'pending') {
          throw Exception('Pengajuan sudah diproses.');
        }

        tx.update(bookingRef, {'status': 'approved'});

        if (kostRef != null && kostSnap != null && kostSnap.exists) {
          final kostData = kostSnap.data() as Map<String, dynamic>?;
          final current = ((kostData?['availableRooms'] ?? 3) as num).toInt();
          final remaining = current > 0 ? current - 1 : 0;
          tx.update(kostRef, {
            'availableRooms': remaining,
            'isAvailable': remaining > 0,
          });
        }
      });
      return true;
    } catch (e) {
      print('Error approving booking: $e');
      return false;
    }
  }

  Future<bool> submitComplaint({
    required String kostId,
    required String kostName,
    required String ownerId,
    required String seekerId,
    required String seekerName,
    required String seekerEmail,
    required String category,
    required String detail,
  }) async {
    try {
      final encryptedDetail = ChatEncryptionService.encryptMessage(detail);
      await _firestore.collection('complaints').add({
        'kostId': kostId,
        'kostName': kostName,
        'ownerId': ownerId,
        'seekerId': seekerId,
        'seekerName': seekerName,
        'seekerEmail': seekerEmail,
        'category': category,
        'detail': encryptedDetail,
        'isEncrypted': true,
        'status': 'Menunggu Tindakan',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      print('Error submitting complaint: $e');
      return false;
    }
  }

  Stream<QuerySnapshot> getOwnerComplaintsStream(String ownerId) {
    return _firestore.collection('complaints').snapshots();
  }

  Future<bool> updateComplaintStatus(String complaintId, String status) async {
    try {
      await _firestore.collection('complaints').doc(complaintId).update({
        'status': status,
      });
      return true;
    } catch (e) {
      print('Error updating complaint status: $e');
      return false;
    }
  }

  Future<bool> saveOrUpdateUser({
    required String uid,
    required String name,
    required String email,
    required String phone,
    required String role,
    String? institutionOrBusiness,
  }) async {
    try {
      await _firestore.collection('users').doc(uid).set({
        'uid': uid,
        'name': name,
        'email': email,
        'phone': phone,
        'role': role,
        'institutionOrBusiness': institutionOrBusiness ?? '',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (e) {
      print('Error saving user: $e');
      return false;
    }
  }

  Future<bool> sendMessage({
    required String kostId,
    required String kostTitle,
    String ownerId = '',
    required String seekerId,
    required String seekerName,
    required String seekerEmail,
    required String message,
  }) async {
    try {
      var resolvedOwnerId = ownerId.trim();
      if (resolvedOwnerId.isEmpty && kostId.isNotEmpty) {
        final kostDoc = await _firestore.collection('kosts').doc(kostId).get();
        if (kostDoc.exists) {
          resolvedOwnerId = (kostDoc.data()?['ownerId'] ?? '').toString().trim();
        }
      }

      final encryptedMessage = ChatEncryptionService.encryptMessage(message);

      await _firestore.collection('messages').add({
        'kostId': kostId,
        'kostTitle': kostTitle,
        'ownerId': resolvedOwnerId,
        'seekerId': seekerId,
        'seekerName': seekerName,
        'seekerEmail': seekerEmail,
        'message': encryptedMessage,
        'isEncrypted': true,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      print('Error sending message: $e');
      return false;
    }
  }

  Stream<QuerySnapshot> getMessagesStream() {
    return _firestore.collection('messages').snapshots();
  }

  Stream<QuerySnapshot> getOwnerMessagesStream(String ownerId) {
    return _firestore
        .collection('messages')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots();
  }

  Future<bool> markMessageRead(String messageId) async {
    try {
      await _firestore.collection('messages').doc(messageId).update({
        'isRead': true,
      });
      return true;
    } catch (e) {
      print('Error marking message read: $e');
      return false;
    }
  }

  Future<bool> replyMessage({
    required String messageId,
    required String replyText,
  }) async {
    try {
      final isAlreadyEncrypted =
          ChatEncryptionService.decryptMessage(replyText) != replyText;
      final encryptedReply = isAlreadyEncrypted
          ? replyText
          : ChatEncryptionService.encryptMessage(replyText);

      await _firestore.collection('messages').doc(messageId).update({
        'reply': encryptedReply,
        'isEncrypted': true,
        'repliedAt': FieldValue.serverTimestamp(),
        'isRead': true,
      });
      return true;
    } catch (e) {
      print('Error replying message: $e');
      return false;
    }
  }

  Future<List<String>?> getFavoriteKostIds(String userId) async {
    try {
      final doc = await _firestore.collection('favorites').doc(userId).get();
      if (!doc.exists) return null;
      return List<String>.from(doc.data()?['kostIds'] ?? []);
    } catch (e) {
      print('Error getting favorites: $e');
      return null;
    }
  }

  Future<bool> saveFavoriteKostId(String userId, List<String> kostIds) async {
    try {
      await _firestore.collection('favorites').doc(userId).set({
        'userId': userId,
        'kostIds': kostIds,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (e) {
      print('Error saving Favorites: $e');
      return false;
    }
  }

  Kost _mapToKost(String id, Map<String, dynamic> data) {
    return Kost(
      id: id,
      categoryId: data['categoryId'] ?? '',
      title: data['title'] ?? '',
      location: data['location'] ?? '',
      price: data['price'] ?? '',
      rating: (data['rating'] ?? 0.0).toDouble(),
      imageUrl: data['imageUrl'] ?? '',
      latitude: (data['latitude'] ?? 0.0).toDouble(),
      longitude: (data['longitude'] ?? 0.0).toDouble(),
      facilities: List<String>.from(data['facilities'] ?? []),
      ownerId: data['ownerId'] ?? '',
      ownerName: data['ownerName'] ?? '',
      ownerPhone: data['ownerPhone'] ?? '',
      description: data['description'] ?? '',
      isAvailable: data['isAvailable'] ?? true,
      availableRooms: ((data['availableRooms'] ?? 3) as num).toInt(),
      genderRule: data['genderRule'],
      marriageStatus: data['marriageStatus'],
      maxOccupants: data['maxOccupants'],
    );
  }

  Map<String, dynamic> _kostToMap(Kost kost) {
    return {
      'categoryId': kost.categoryId,
      'title': kost.title,
      'location': kost.location,
      'price': kost.price,
      'rating': kost.rating,
      'imageUrl': kost.imageUrl,
      'latitude': kost.latitude,
      'longitude': kost.longitude,
      'facilities': kost.facilities,
      'ownerId': kost.ownerId,
      'ownerName': kost.ownerName,
      'ownerPhone': kost.ownerPhone,
      'description': kost.description,
      'isAvailable': kost.isAvailable,
      'availableRooms': kost.availableRooms,
      'genderRule': kost.genderRule,
      'marriageStatus': kost.marriageStatus,
      'maxOccupants': kost.maxOccupants,
    };
  }
}