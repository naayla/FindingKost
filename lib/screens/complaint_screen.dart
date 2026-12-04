import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kost_model.dart';
import '../providers/app_state.dart';
import '../services/firebase_service.dart';

class ComplaintScreen extends StatefulWidget {
  final Kost? item; // Opsional: Kos yang sedang dilihat jika diakses dari detail kos

  const ComplaintScreen({super.key, this.item});

  @override
  State<ComplaintScreen> createState() => _ComplaintScreenState();
}

class _ComplaintScreenState extends State<ComplaintScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _localReports = <String>[];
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
    final isOwner = appState.isOwner;

    setState(() => _isLoading = true);

    try {
      // Tentukan data kos (jika diakses dari detail kos, gunakan widget.item; jika umum, gunakan default/aplikasi)
      final kostId = widget.item?.id ?? 'general_app_complaint';
      final kostName = widget.item?.title ?? 'Layanan Umum Aplikasi';
      final ownerId = widget.item?.ownerId.isNotEmpty == true
          ? widget.item!.ownerId
          : 'owner_default'; // Pastikan ownerId valid agar tampil di inbox pemilik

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

      if (success) {
        setState(() {
          _localReports.insert(0, '[$_category] ${_descriptionController.text.trim()}');
          _descriptionController.clear();
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pengaduan berhasil dikirim dan disimpan ke sistem!'),
              backgroundColor: Color(0xFF2D6A4F),
            ),
          );
        }
      } else {
        throw Exception('Gagal menyimpan ke database.');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Terjadi kesalahan: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isOwner = context.watch<AppState>().isOwner;

    final categoriesList = isOwner
        ? const [
      DropdownMenuItem(value: 'Keluhan Aplikasi', child: Text('Keluhan Aplikasi')),
      DropdownMenuItem(value: 'Bantuan Peta Location', child: Text('Bantuan Peta Location')),
      DropdownMenuItem(value: 'Informasi Akun Pemilik', child: Text('Informasi Akun Pemilik')),
      DropdownMenuItem(value: 'Lainnya', child: Text('Lainnya')),
    ]
        : const [
      DropdownMenuItem(value: 'Fasilitas kos', child: Text('Fasilitas kos')),
      DropdownMenuItem(value: 'Informasi kos tidak sesuai', child: Text('Informasi kos tidak sesuai')),
      DropdownMenuItem(value: 'Pemilik tidak merespon', child: Text('Pemilik tidak merespon')),
      DropdownMenuItem(value: 'Kendala aplikasi', child: Text('Kendala aplikasi')),
      DropdownMenuItem(value: 'Lainnya', child: Text('Lainnya')),
    ];

    final availableValues = categoriesList.map((e) => e.value).toList();
    if (_category == null || !availableValues.contains(_category)) {
      _category = availableValues.first;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Pusat Pengaduan & Layanan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text(
            isOwner ? 'Ada Kendala\nPengelolaan?' : 'Ada Kendala Atau\nPengaduan Kos?',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.18,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isOwner
                ? 'Sampaikan keluhan teknis atau bantuan pendaftaran properti kos kepada tim bantuan Finding Kost.'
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
                  value: _category,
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
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                        : const Icon(Icons.send_rounded),
                    label: Text(_isLoading ? 'Mengirim...' : 'Kirim Laporan Pengaduan'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'Riwayat Pengaduan Sesi Ini',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          if (_localReports.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Belum ada laporan pengaduan yang dikirim.',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            )
          else
            for (final report in _localReports)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: colors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          report,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}