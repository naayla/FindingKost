import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kost_model.dart';
import '../providers/app_state.dart';
import '../services/chat_encryption_service.dart';
import '../services/firebase_service.dart';

class ComplaintScreen extends StatefulWidget {
  final Kost? item;

  const ComplaintScreen({super.key, this.item});

  @override
  State<ComplaintScreen> createState() => _ComplaintScreenState();
}

class _ComplaintScreenState extends State<ComplaintScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  bool _isLoading = false;

  String? _category;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) return;

    final appState = context.read<AppState>();
    final user = appState.currentUser;

    setState(() => _isLoading = true);

    try {
      final kostId = widget.item?.id ?? 'general_app_complaint';
      final kostName = widget.item?.title ?? 'Layanan Umum Aplikasi';
      final ownerId = (widget.item?.ownerId.isNotEmpty == true)
          ? widget.item!.ownerId
          : 'admin_support';

      final success = await FirebaseService().submitComplaint(
        kostId: kostId,
        kostName: kostName,
        ownerId: ownerId,
        seekerId: user.id,
        seekerName: user.name,
        seekerEmail: user.email,
        category: _category ?? 'Lainnya',
        detail: _descriptionController.text.trim(),
      );

      if (!success) {
        throw Exception('Gagal menyimpan ke database.');
      }

      _descriptionController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pengaduan berhasil dikirim dan disimpan ke sistem!'),
            backgroundColor: Color(0xFF2D6A4F),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi kesalahan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Stream<QuerySnapshot> _complaintsStream(
      AppState appState,
      ) {
    final col = FirebaseFirestore.instance.collection('complaints');
    if (appState.isAdmin) {
      return col.snapshots();
    }
    return col
        .where('seekerId', isEqualTo: appState.currentUser.id)
        .snapshots();
  }

  Future<void> _updateStatus(String docId, String nextStatus) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await FirebaseService().updateComplaintStatus(docId, nextStatus);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Status pengaduan diubah menjadi "$nextStatus".'
              : 'Gagal memperbarui status pengaduan.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final colors = Theme.of(context).colorScheme;
    final isOwner = appState.isOwner;
    final isAdmin = appState.isAdmin;

    final categoriesList = isOwner
        ? const [
      DropdownMenuItem(
        value: 'Keluhan Aplikasi',
        child: Text('Keluhan Aplikasi'),
      ),
      DropdownMenuItem(
        value: 'Bantuan Peta Location',
        child: Text('Bantuan Peta Location'),
      ),
      DropdownMenuItem(
        value: 'Informasi Akun Pemilik',
        child: Text('Informasi Akun Pemilik'),
      ),
      DropdownMenuItem(value: 'Lainnya', child: Text('Lainnya')),
    ]
        : const [
      DropdownMenuItem(
        value: 'Fasilitas kos',
        child: Text('Fasilitas kos'),
      ),
      DropdownMenuItem(
        value: 'Informasi kos tidak sesuai',
        child: Text('Informasi kos tidak sesuai'),
      ),
      DropdownMenuItem(
        value: 'Pemilik tidak merespon',
        child: Text('Pemilik tidak merespon'),
      ),
      DropdownMenuItem(
        value: 'Kendala aplikasi',
        child: Text('Kendala aplikasi'),
      ),
      DropdownMenuItem(value: 'Lainnya', child: Text('Lainnya')),
    ];

    final availableValues = categoriesList.map((e) => e.value).toList();
    if (_category == null || !availableValues.contains(_category)) {
      _category = availableValues.first;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isAdmin ? 'Moderasi Pengaduan' : 'Pusat Pengaduan & Layanan',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          if (!isAdmin) ...[
            Text(
              isOwner
                  ? 'Ada Kendala\nPengelolaan?'
                  : 'Ada Kendala Atau\nPengaduan Kos?',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.18,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isOwner
                  ? 'Sampaikan keluhan teknis atau bantuan pendaftaran properti kos Anda. Laporan tersimpan privat di riwayat Anda.'
                  : (widget.item != null
                  ? 'Pengaduan untuk kos: ${widget.item!.title}'
                  : 'Ceritakan kendala atau informasi kos yang tidak akurat kepada tim bantuan kami.'),
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 22),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: const InputDecoration(
                      labelText: 'Kategori Laporan',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: categoriesList,
                    onChanged: (value) {
                      if (value != null) setState(() => _category = value);
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('report-description'),
                    controller: _descriptionController,
                    minLines: 4,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      alignLabelWithHint: true,
                      labelText: 'Detail Pengaduan',
                      hintText: 'Jelaskan secara detail apa yang terjadi...',
                    ),
                    validator: (value) => value == null || value.trim().length < 8
                        ? 'Isi pengaduan minimal 8 karakter.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      key: const Key('report-submit'),
                      onPressed: _isLoading ? null : _submitReport,
                      icon: _isLoading
                          ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                          : const Icon(Icons.send_rounded),
                      label: Text(
                        _isLoading ? 'Mengirim...' : 'Kirim Laporan Pengaduan',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
          ],
          Text(
            isAdmin
                ? 'Semua Laporan Pengaduan Pengguna'
                : 'Riwayat Pengaduan Anda',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          StreamBuilder<QuerySnapshot>(
          stream: _complaintsStream(appState),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              );
            }
            if (snapshot.hasError) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Gagal memuat pengaduan: ${snapshot.error}',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
              );
            }

            final docs = List.of(snapshot.data?.docs ?? [])
              ..sort((a, b) {
                final aTime = (a.data()['createdAt'] as Timestamp?)?.toDate() ??
                    DateTime(2000);
                final bTime = (b.data()['createdAt'] as Timestamp?)?.toDate() ??
                    DateTime(2000);
                return bTime.compareTo(aTime);
              });

            if (docs.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Belum ada laporan pengaduan yang tercatat.',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
              );
            }

            return Column(
              children: [
                for (final doc in docs) ...[
                  _ComplaintTile(
                    docId: doc.id,
                    data: doc.data(),
                    canModerate: isAdmin,
                    isAdmin: isAdmin,
                    onStatusChange: (next) => _updateStatus(doc.id, next),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            );
          },
          ),
        ],
      ),
    );
  }
}

class _ComplaintTile extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> data;
  final bool canModerate;
  final bool isAdmin;
  final ValueChanged<String> onStatusChange;

  const _ComplaintTile({
    required this.docId,
    required this.data,
    required this.canModerate,
    required this.isAdmin,
    required this.onStatusChange,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final category = (data['category'] ?? 'Lainnya').toString();
    final kostName = (data['kostName'] ?? '-').toString();
    final seekerName = (data['seekerName'] ?? '-').toString();
    final rawDetail = (data['detail'] ?? '-').toString();
    final isEncrypted = data['isEncrypted'] == true;
    final detail = isEncrypted
        ? ChatEncryptionService.decryptMessage(rawDetail)
        : rawDetail;
    final status = (data['status'] ?? 'Menunggu Tindakan').toString();
    final isDone = status == 'Selesai Ditangani';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '[$category] $kostName',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDone
                      ? Colors.green.withValues(alpha: 0.15)
                      : Colors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isDone ? Colors.green : Colors.orange,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Pelapor: $seekerName',
            style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 6),
          Text(detail, style: const TextStyle(fontSize: 13)),
          if (canModerate && !isDone) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (isAdmin && status != 'Diproses') ...[
                  OutlinedButton(
                    onPressed: () => onStatusChange('Diproses'),
                    child: const Text('Proses'),
                  ),
                  const SizedBox(width: 8),
                ],
                FilledButton(
                  onPressed: () => onStatusChange('Selesai Ditangani'),
                  child: const Text('Tandai Selesai'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}