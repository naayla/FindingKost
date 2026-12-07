import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_role.dart';
import '../providers/app_state.dart';
import 'activity_screen.dart';
import 'main_navigation_screen.dart';
import 'settings_screen.dart';
import '../services/firebase_service.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onNavigateToCatalog; // 1. Tambahkan parameter callback

  const ProfileScreen({super.key, this.onNavigateToCatalog});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _firestoreName = '';
  String _firestoreEmail = '';
  String _firestorePhone = '';
  String _firestoreInstitution = '';
  bool _isLoadingProfile = true;
  bool _isUploadingData = false;

  @override
  void initState() {
    super.initState();
    _fetchUserProfileFromFirestore();
  }

  // Mengambil data profil terbaru langsung dari collection 'users' di Firestore
  Future<void> _fetchUserProfileFromFirestore() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (doc.exists && doc.data() != null && mounted) {
          final data = doc.data()!;
          setState(() {
            _firestoreName = (data['name'] ?? '').toString();
            _firestoreEmail = (data['email'] ?? user.email ?? '').toString();
            _firestorePhone = (data['phone'] ?? '').toString();
            _firestoreInstitution =
                (data['institutionOrBusiness'] ?? '').toString();
          });
        }
      }
    } catch (e) {
      print('Gagal memuat profil dari Firestore: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingProfile = false;
        });
      }
    }
  }

  // Fungsi untuk mengunggah Data Dummy (20 Kos) ke Firebase
  Future<void> _uploadDummyDataToFirebase() async {
    setState(() {
      _isUploadingData = true;
    });

    try {
      final appState = Provider.of<AppState>(context, listen: false);
      final firebaseService = FirebaseService();

      int successCount = 0;
      for (final kost in appState.items) {
        final newKost = kost.copyWith(id: '');
        final resultId = await firebaseService.addKost(newKost);
        if (resultId != null) {
          successCount++;
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '$successCount data kos berhasil diunggah ke Firebase!',
            ),
            backgroundColor: const Color(0xFF2D6A4F),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengunggah data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingData = false;
        });
      }
    }
  }

  String _getInitials(String name) {
    List<String> names = name.trim().split(' ');
    if (names.length >= 2 && names[0].isNotEmpty && names[1].isNotEmpty) {
      return '${names[0][0]}${names[1][0]}'.toUpperCase();
    } else if (names.isNotEmpty && names[0].isNotEmpty) {
      return names[0][0].toUpperCase();
    }
    return '?';
  }

  // 2. Tangani tombol kembali agar langsung ke tab Katalog jika dibuka dari menu bawah
  void _handleBackNavigation() {
    if (widget.onNavigateToCatalog != null) {
      widget.onNavigateToCatalog!();
    } else if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final appState = context.watch<AppState>();
    final currentUser = appState.currentUser;
    final isOwner = currentUser.role == UserRole.pemilikKost;

    // Prioritaskan data Firestore, fallback ke AppState
    final userName = _firestoreName.isNotEmpty
        ? _firestoreName
        : (currentUser.name.isNotEmpty ? currentUser.name : 'Pengguna');
    final userEmail = _firestoreEmail.isNotEmpty
        ? _firestoreEmail
        : currentUser.email;
    final userPhone = _firestorePhone.isNotEmpty
        ? _firestorePhone
        : currentUser.phone;
    final userCampus = _firestoreInstitution.isNotEmpty
        ? _firestoreInstitution
        : (currentUser.institutionOrBusiness ?? '');

    final initials = _getInitials(userName);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _handleBackNavigation, // 3. Sambungkan ke fungsi back kustom
        ),
        title: const Text(
          'Profil Pengguna',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoadingProfile
          ? const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF2D6A4F),
        ),
      )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF386A58),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                    child: Text(
                      initials,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    userName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isOwner ? 'Akun Pemilik Kost' : 'Akun Pencari Kost',
                      style: const TextStyle(
                          fontSize: 11, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () {
                          final newRole = isOwner
                              ? UserRole.pencariKost
                              : UserRole.pemilikKost;
                          appState.setRole(newRole);
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                              const MainNavigationScreen(),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.swap_horiz,
                          size: 14,
                          color: Color(0xFF2D5545),
                        ),
                        label: Text(
                          isOwner ? 'Mode Pencari' : 'Mode Pemilik',
                          style: const TextStyle(
                            color: Color(0xFF2D5545),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.bookmark_border_rounded,
                            size: 20),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appState.favoriteKostIds.length.toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const Text(
                              'Kos Tersimpan',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.category_outlined, size: 20),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appState.categories.length.toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const Text(
                              'Kategori Kos',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            if (!isOwner) ...[
              const SizedBox(height: 20),
              InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const ActivityScreen()),
                ),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: colors.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.history_edu_rounded,
                          color: colors.primary),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Riwayat Booking & Aktivitas',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Lihat status pengajuan sewa dan log aktivitas',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded,
                          size: 16),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 24),

            const Text(
              'Informasi Akun',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 12),

            _buildInfoCard(
              icon: Icons.mail_outline_rounded,
              title: 'Email Registered',
              subtitle: userEmail.isEmpty ? '-' : userEmail,
            ),
            const SizedBox(height: 10),

            _buildInfoCard(
              icon: Icons.phone_outlined,
              title: 'Nomor WhatsApp / Kontak',
              subtitle: userPhone.isEmpty ? '-' : userPhone,
            ),
            const SizedBox(height: 10),

            _buildInfoCard(
              icon: Icons.school_outlined,
              title: 'Institusi / Kampus / Usaha',
              subtitle: userCampus.isEmpty ? '-' : userCampus,
            ),

            const SizedBox(height: 24),

            // DEV MENU: UPLOAD FIREBASE
            const Text(
              'Developer Menu (Hanya Sementara)',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Colors.amber,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed:
                _isUploadingData ? null : _uploadDummyDataToFirebase,
                icon: _isUploadingData
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Icon(Icons.cloud_upload_rounded),
                label: Text(
                  _isUploadingData
                      ? 'Mengunggah ke Firebase...'
                      : 'Upload Data Kos (Dummy) ke Firebase',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.amber.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Klik tombol di atas untuk memindahkan data kos ke dalam database Firestore.',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),

            const SizedBox(height: 24),

            // MENU APLIKASI
            const Text(
              'Menu Aplikasi',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 12),

            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.settings_outlined,
                        color: colors.onPrimaryContainer,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pengaturan Aplikasi',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Tampilan mode gelap, notifikasi, dan tentang',
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded,
                        color: Colors.grey),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F5F2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFD4E8DC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFF2D5545), size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: subtitle == '-' ? Colors.grey : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}