import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/kost_model.dart';
import '../models/category.dart';

class FirebaseService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// Mengambil semua data Kos dari Firestore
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

  /// Menambahkan data Kos baru ke Firestore
  Future<String?> addKost(Kost kost) async {
    try {
      final data = _kostToMap(kost);
      // Jika id kosong, biarkan firestore men-generate id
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

  /// Memperbarui data Kos di Firestore
  Future<bool> updateKost(Kost kost) async {
    try {
      await _firestore.collection('kosts').doc(kost.id).update(_kostToMap(kost));
      return true;
    } catch (e) {
      print('Error updating kost: $e');
      return false;
    }
  }

  /// Menghapus Kos dari Firestore
  Future<bool> deleteKost(String id) async {
    try {
      await _firestore.collection('kosts').doc(id).delete();
      return true;
    } catch (e) {
      print('Error deleting kost: $e');
      return false;
    }
  }
  /// Mendengarkan perubahan data Kos secara real-time
  Stream<List<Kost>> getKostsStream() {
    return _firestore.collection('kosts').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => _mapToKost(doc.id, doc.data())).toList();
    });
  }

  /// Mengambil semua data Kategori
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

  /// Mengajukan sewa kos baru (disimpan ke collection 'bookings')
  Future<String?> submitBooking({
    required String kostId,
    required String kostName,
    required String seekerId,
    required String seekerName,
    required String seekerEmail,
    required String ownerId,
    required dynamic price,
    String kostImageUrl='',
    String seekerGender='',
    String seekerMarriageStatus='',
    String occupantsCount='',
    String durationMonths='',
    String startDate='',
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
        'status': 'pending', // Status awal: menunggu persetujuan pemilik
        'createdAt': FieldValue.serverTimestamp(),
      });
      return docRef.id;
    } catch (e) {
      print('Error submitting booking: $e');
      return null;
    }
  }

  /// Mengambil daftar pengajuan sewa secara real-time untuk Pemilik Kos
  Stream<QuerySnapshot> getBookingsStream() {
    return _firestore
        .collection('bookings')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  /// Memperbarui status pengajuan sewa (approved / rejected)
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
      print('APPROVE mulai: bookingId=$bookingId, kostId=$kostId');
      await _firestore.runTransaction((tx) async {
        final bookingRef = _firestore.collection('bookings').doc(bookingId);
        final bookingSnap = await tx.get(bookingRef);

        DocumentSnapshot<Map<String, dynamic>>? kostSnap;
        DocumentReference<Map<String, dynamic>>? kostRef;
        if (kostId.isNotEmpty) {
          kostRef = _firestore.collection('kosts').doc(kostId);
          kostSnap = await tx.get(kostRef);
        }

        print('APPROVE status booking=${bookingSnap.data()?['status']}, '
            'kost ditemukan=${kostSnap?.exists}, '
            'availableRooms=${kostSnap?.data()?['availableRooms']}');

        if (!bookingSnap.exists || bookingSnap.data()?['status'] != 'pending') {
          throw Exception('Pengajuan sudah diproses.');
        }

        tx.update(bookingRef, {'status': 'approved'});

        if (kostRef != null && kostSnap != null && kostSnap.exists) {
          final current =
          ((kostSnap.data()?['availableRooms'] ?? 3) as num).toInt();
          final remaining = current > 0 ? current - 1 : 0;
          print('APPROVE kamar: $current -> $remaining');
          tx.update(kostRef, {
            'availableRooms': remaining,
            'isAvailable': remaining > 0,
          });
        }
      });
      print('APPROVE selesai sukses');
      return true;
    } catch (e) {
      print('Error approving booking: $e');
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
        'institutionOrBusiness': institutionOrBusiness ??'',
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
    required String seekerId,
    required String seekerName,
    required String seekerEmail,
    required String message,
}) async {
    try {
      await _firestore.collection('messages').add({
        'kostId': kostId,
        'kostTitle': kostTitle,
        'seekerId': seekerId,
        'seekerName': seekerName,
        'seekerEmail': seekerEmail,
        'message': message,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      print ('Error sending message: $e');
      return false;
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getMessagesStream() {
    return _firestore.collection('messages').snapshots();
  }

  Future<bool> markMessageRead(String messageId) async{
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

  Future<List<String>?> getFavoriteKostIds(String userId) async {
    try{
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
