import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/booking_model.dart';
import '../providers/app_state.dart';
import '../services/firebase_service.dart';

class OwnerInboxScreen extends StatelessWidget {
  const OwnerInboxScreen({super.key});

  static BookingModel _bookingFromDoc(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    String text(String key) {
      final value = data[key];
      if (value == null || value.toString().trim().isEmpty) return '-';
      return value.toString();
    }

    final rawStatus = (data['status'] ?? 'pending').toString();
    final status = rawStatus == 'approved'
        ? 'Disetujui'
        : rawStatus == 'rejected'
        ? 'Ditolak'
        : 'Menunggu Konfirmasi';

    return BookingModel(
      id: doc.id,
      kostId: (data['kostId'] ?? '').toString(),
      kostTitle: text('kostName'),
      kostImageUrl: (data['kostImageUrl'] ?? '').toString(),
      userName: text('seekerName'),
      userEmail: text('seekerEmail'),
      seekerGender: text('seekerGender'),
      seekerMarriageStatus: text('seekerMarriageStatus'),
      occupantsCount: text('occupantsCount'),
      durationMonths: text('durationMonths'),
      startDate: text('startDate'),
      status: status,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  void _showOwnerBookingDialog(BuildContext context, BookingModel booking) {
    final appState = context.read<AppState>();
    final isPending = booking.status == 'Menunggu Konfirmasi';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kelola Pengajuan Sewa'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(booking.kostTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const Divider(height: 20),
            Text('• Nama Pemesan: ${booking.userName}', style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 6),
            Text('• Email: ${booking.userEmail}', style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 6),
            Text('• Gender: ${booking.seekerGender}', style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 6),
            Text('• Status Nikah: ${booking.seekerMarriageStatus}', style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 6),
            Text('• Kapasitas / Orang: ${booking.occupantsCount}', style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 6),
            Text('• Durasi Sewa: ${booking.durationMonths}', style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 6),
            Text('• Rencana Masuk: ${booking.startDate}', style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: booking.status == 'Disetujui'
                    ? Colors.green.withValues(alpha: 0.15)
                    : booking.status == 'Ditolak'
                    ? Colors.red.withValues(alpha: 0.15)
                    : Colors.orange.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Status: ${booking.status}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: booking.status == 'Disetujui'
                      ? Colors.green
                      : booking.status == 'Ditolak'
                      ? Colors.red
                      : Colors.orange,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
          if (isPending) ...[
            OutlinedButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(context);
                final ok = await FirebaseService()
                    .updateBookingStatus(booking.id, 'rejected');
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      ok ? 'Pengajuan sewa ditolak.' : 'Gagal menolak pengajuan.',
                    ),
                  ),
                );
              },
              style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Tolak'),
            ),
            FilledButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(context);
                final ok = await FirebaseService()
                    .approveBooking(booking.id, booking.kostId);
                if (ok) {
                  // Muat ulang daftar kos agar sisa kamar ikut ter-update
                  await appState.reloadData();
                }
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      ok ? 'Pengajuan sewa disetujui!' : 'Gagal menyetujui pengajuan.',
                    ),
                  ),
                );
              },
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2D6A4F)),
              child: const Text('Setujui'),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final colors = Theme.of(context).colorScheme;
    final messages = appState.ownerMessages;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Pesan & Pengajuan Masuk',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Pesan Chat'),
              Tab(text: 'Pengajuan Sewa'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            messages.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox_outlined, size: 64, color: colors.outline),
                  const SizedBox(height: 12),
                  const Text(
                    'Belum ada pesan chat dari pencari kos',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pesan dari pencari kos akan muncul di sini secara real-time.',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final msg = messages[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: colors.primaryContainer,
                              child: Text(
                                msg.seekerName.isNotEmpty ? msg.seekerName[0].toUpperCase() : 'P',
                                style: TextStyle(color: colors.onPrimaryContainer, fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    msg.seekerName,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Icon(Icons.email_outlined, size: 12, color: colors.primary),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Email: ${msg.seekerEmail}',
                                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: colors.primary),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (!msg.isRead)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'Baru',
                                  style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                          ],
                        ),
                        const Divider(height: 20),
                        Text(
                          'Kos: ${msg.kostTitle}',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: colors.secondary),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            msg.message,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () {
                                appState.markMessageAsRead(msg.id);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Membalas pesan ke ${msg.seekerEmail}...')),
                                );
                              },
                              icon: const Icon(Icons.reply_rounded, size: 16),
                              label: const Text('Balas Pesan'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                minimumSize: const Size(0, 36),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            // --- TAB PENGAJUAN SEWA: dibaca real-time dari Firestore ---
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseService().getBookingsStream(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Gagal memuat pengajuan sewa: ${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final bookings =
                (snapshot.data?.docs ?? []).map(_bookingFromDoc).toList();

                if (bookings.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bookmark_border_rounded, size: 64, color: colors.outline),
                        const SizedBox(height: 12),
                        const Text(
                          'Belum ada pengajuan sewa masuk',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Pengajuan sewa dari pencari kos akan muncul di sini.',
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: bookings.length,
                  itemBuilder: (context, index) {
                    final booking = bookings[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _showOwnerBookingDialog(context, booking),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      booking.kostTitle,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: booking.status == 'Disetujui'
                                          ? Colors.green.withValues(alpha: 0.15)
                                          : booking.status == 'Ditolak'
                                          ? Colors.red.withValues(alpha: 0.15)
                                          : Colors.orange.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      booking.status,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: booking.status == 'Disetujui'
                                            ? Colors.green
                                            : booking.status == 'Ditolak'
                                            ? Colors.red
                                            : Colors.orange,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 16),
                              Row(
                                children: [
                                  const Icon(Icons.person_outline_rounded, size: 14, color: Colors.grey),
                                  const SizedBox(width: 6),
                                  Text('Pencari: ${booking.userName}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.email_outlined, size: 14, color: Colors.grey),
                                  const SizedBox(width: 6),
                                  Text('Email: ${booking.userEmail}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: colors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('• Gender: ${booking.seekerGender}', style: const TextStyle(fontSize: 12)),
                                    const SizedBox(height: 2),
                                    Text('• Status Nikah: ${booking.seekerMarriageStatus}', style: const TextStyle(fontSize: 12)),
                                    const SizedBox(height: 2),
                                    Text('• Kapasitas/Orang: ${booking.occupantsCount}', style: const TextStyle(fontSize: 12)),
                                    const SizedBox(height: 2),
                                    Text('• Durasi: ${booking.durationMonths} (Masuk: ${booking.startDate})', style: const TextStyle(fontSize: 12)),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    'Ketuk untuk kelola / konfirmasi',
                                    style: TextStyle(fontSize: 11, color: colors.primary, fontStyle: FontStyle.italic),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(Icons.arrow_forward_ios_rounded, size: 12, color: colors.primary),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}