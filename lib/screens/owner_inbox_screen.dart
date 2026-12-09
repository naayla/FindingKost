import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/booking_model.dart';
import '../providers/app_state.dart';
import '../services/chat_encryption_service.dart';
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
            Text(
              booking.kostTitle,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const Divider(height: 20),
            Text(
              '• Nama Pemesan: ${booking.userName}',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 6),
            Text(
              '• Email: ${booking.userEmail}',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 6),
            Text(
              '• Gender: ${booking.seekerGender}',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 6),
            Text(
              '• Status Nikah: ${booking.seekerMarriageStatus}',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 6),
            Text(
              '• Kapasitas / Orang: ${booking.occupantsCount}',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 6),
            Text(
              '• Durasi Sewa: ${booking.durationMonths}',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 6),
            Text(
              '• Rencana Masuk: ${booking.startDate}',
              style: const TextStyle(fontSize: 13),
            ),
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
                  await appState.reloadData();
                }
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'Pengajuan sewa disetujui!'
                          : 'Gagal menyetujui pengajuan.',
                    ),
                  ),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2D6A4F),
              ),
              child: const Text('Setujui'),
            ),
          ],
        ],
      ),
    );
  }

  void _showReplyDialog(BuildContext context, dynamic msg, AppState appState) {
    final replyController = TextEditingController();
    final decryptedIncoming =
    ChatEncryptionService.decryptMessage(msg.message.toString());

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Balas ke ${msg.seekerName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kos: ${msg.kostTitle}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '"$decryptedIncoming"',
                style:
                const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: replyController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Tulis balasan Anda',
                hintText: 'Contoh: Halo, kamar masih tersedia...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton.icon(
            onPressed: () async {
              final text = replyController.text.trim();
              if (text.isEmpty) return;

              final messenger = ScaffoldMessenger.of(context);
              Navigator.pop(dialogContext);

              final msgId = (msg.id ?? '').toString().trim();
              if (msgId.isEmpty) {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Gagal mengirim balasan: ID pesan kosong.'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              try {
                appState.markMessageAsRead(msgId);
                final ok = await FirebaseService().replyMessage(
                  messageId: msgId,
                  replyText: text,
                );

                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'Balasan berhasil dikirim ke ${msg.seekerName}!'
                          : 'Gagal mengirim balasan.',
                    ),
                    backgroundColor: ok ? const Color(0xFF2D6A4F) : Colors.red,
                  ),
                );
              } catch (e) {
                debugPrint('Error replyMessage: $e');
                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Gagal mengirim balasan: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2D6A4F),
            ),
            icon: const Icon(Icons.send_rounded, size: 16),
            label: const Text('Kirim'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final colors = Theme.of(context).colorScheme;
    final messages = appState.ownerMessages;
    final ownerId = appState.currentUser.id;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Pesan & Pengajuan Masuk',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          bottom: const TabBar(
            isScrollable: false,
            labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            unselectedLabelStyle: TextStyle(fontSize: 12),
            labelPadding: EdgeInsets.symmetric(horizontal: 4),
            tabs: [
              Tab(text: 'Pesan Chat'),
              Tab(text: 'Pengajuan Sewa'),
              Tab(text: 'Pengaduan Masuk'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // --- TAB 1: PESAN CHAT ---
            messages.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox_outlined,
                      size: 64, color: colors.outline),
                  const SizedBox(height: 12),
                  const Text(
                    'Belum ada pesan chat dari pencari kos',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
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
                final decryptedText = ChatEncryptionService.decryptMessage(
                  msg.message.toString(),
                );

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
                                msg.seekerName.isNotEmpty
                                    ? msg.seekerName[0].toUpperCase()
                                    : 'P',
                                style: TextStyle(
                                  color: colors.onPrimaryContainer,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    msg.seekerName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Icon(Icons.email_outlined,
                                          size: 12,
                                          color: colors.primary),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          'Email: ${msg.seekerEmail}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: colors.primary,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (!msg.isRead)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'Baru',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const Divider(height: 20),
                        Text(
                          'Kos: ${msg.kostTitle}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: colors.secondary,
                          ),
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
                            decryptedText,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _showReplyDialog(context, msg, appState),
                              icon: const Icon(Icons.reply_rounded,
                                  size: 16),
                              label: const Text('Balas Pesan'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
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

            // --- TAB 2: PENGAJUAN SEWA ---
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
                        style:
                        const TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final bookings = (snapshot.data?.docs ?? [])
                    .map(_bookingFromDoc)
                    .toList();

                if (bookings.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bookmark_border_rounded,
                            size: 64, color: colors.outline),
                        const SizedBox(height: 12),
                        const Text(
                          'Belum ada pengajuan sewa masuk',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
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
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: booking.status == 'Disetujui'
                                          ? Colors.green.withValues(alpha: 0.15)
                                          : booking.status == 'Ditolak'
                                          ? Colors.red.withValues(alpha: 0.15)
                                          : Colors.orange
                                          .withValues(alpha: 0.15),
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
                                  const Icon(Icons.person_outline_rounded,
                                      size: 14, color: Colors.grey),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Pencari: ${booking.userName}',
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.email_outlined,
                                      size: 14, color: Colors.grey),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Email: ${booking.userEmail}',
                                    style: const TextStyle(
                                        fontSize: 12, color: Colors.grey),
                                  ),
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
                                    Text('• Gender: ${booking.seekerGender}',
                                        style: const TextStyle(fontSize: 12)),
                                    const SizedBox(height: 2),
                                    Text(
                                        '• Status Nikah: ${booking.seekerMarriageStatus}',
                                        style: const TextStyle(fontSize: 12)),
                                    const SizedBox(height: 2),
                                    Text(
                                        '• Kapasitas/Orang: ${booking.occupantsCount}',
                                        style: const TextStyle(fontSize: 12)),
                                    const SizedBox(height: 2),
                                    Text(
                                        '• Durasi: ${booking.durationMonths} (Masuk: ${booking.startDate})',
                                        style: const TextStyle(fontSize: 12)),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    'Ketuk untuk kelola / konfirmasi',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: colors.primary,
                                        fontStyle: FontStyle.italic),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(Icons.arrow_forward_ios_rounded,
                                      size: 12, color: colors.primary),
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

            // --- TAB 3: PENGADUAN MASUK DARI PENCARI KOS ---
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseService().getOwnerComplaintsStream(ownerId),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Gagal memuat pengaduan: ${snapshot.error}',
                        textAlign: TextAlign.center,
                        style:
                        const TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final rawDocs = snapshot.data?.docs ?? [];
                final docs = List<QueryDocumentSnapshot>.from(rawDocs)
                  ..sort((a, b) {
                    final aTime = ((a.data() as Map<String, dynamic>)['createdAt']
                    as Timestamp?)
                        ?.toDate() ??
                        DateTime(2000);
                    final bTime = ((b.data() as Map<String, dynamic>)['createdAt']
                    as Timestamp?)
                        ?.toDate() ??
                        DateTime(2000);
                    return bTime.compareTo(aTime);
                  });

                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.report_gmailerrorred_outlined,
                            size: 64, color: colors.outline),
                        const SizedBox(height: 12),
                        const Text(
                          'Belum ada pengaduan dari pencari kos',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Laporan kendala fasilitas atau layanan kos akan muncul di sini secara real-time.',
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final complaintId = docs[index].id;
                    final kostName = (data['kostName'] ?? '-').toString();
                    final seekerName = (data['seekerName'] ?? '-').toString();
                    final seekerEmail = (data['seekerEmail'] ?? '-').toString();
                    final category = (data['category'] ?? '-').toString();
                    final rawDetail = (data['detail'] ?? '-').toString();
                    final isEncrypted = data['isEncrypted'] == true;
                    final detail = isEncrypted
                        ? ChatEncryptionService.decryptMessage(rawDetail)
                        : rawDetail;
                    final status =
                    (data['status'] ?? 'Menunggu Tindakan').toString();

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
                                Expanded(
                                  child: Text(
                                    '[$category] $kostName',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: status == 'Selesai Ditangani'
                                        ? Colors.green.withValues(alpha: 0.15)
                                        : Colors.amber.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    status,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: status == 'Selesai Ditangani'
                                          ? Colors.green
                                          : Colors.brown,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 16),
                            Text(
                              'Pelapor: $seekerName ($seekerEmail)',
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: colors.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                detail,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            if (status != 'Selesai Ditangani') ...[
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () async {
                                      final messenger =
                                      ScaffoldMessenger.of(context);
                                      await FirebaseService()
                                          .updateComplaintStatus(
                                        complaintId,
                                        'Selesai Ditangani',
                                      );
                                      messenger.showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              'Status pengaduan diperbarui menjadi Selesai.'),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                        Icons.check_circle_outline_rounded,
                                        size: 16),
                                    label: const Text('Tandai Selesai'),
                                  ),
                                ],
                              ),
                            ],
                          ],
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