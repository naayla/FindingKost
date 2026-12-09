import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../providers/app_state.dart';

class ChatbotScreen extends StatefulWidget {
  final String? initialMessage;
  final String? ownerName;

  const ChatbotScreen({
    super.key,
    this.initialMessage,
    this.ownerName,
  });

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];

  bool _isSending = false;
  bool _didTriggerInitial = false;

  @override
  void initState() {
    super.initState();
    _messages.add(
      const _ChatMessage(
        text:
        'Hai! Saya asisten cerdas Finding Kost. Ada yang bisa saya bantu hari ini?',
        isUser: false,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didTriggerInitial &&
        widget.initialMessage != null &&
        widget.initialMessage!.trim().isNotEmpty) {
      _didTriggerInitial = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _sendMessage(widget.initialMessage!.trim());
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _cleanAiText(String raw) {
    return raw
        .replaceAll('**', '')
        .replaceAllMapped(
      RegExp(r'^\s*\*\s+', multiLine: true),
          (match) => '• ',
    )
        .replaceAll('*', '')
        .trim();
  }

  Future<String> _buildKostSummary() async {
    try {
      final snap =
      await FirebaseFirestore.instance.collection('kosts').limit(15).get();
      if (snap.docs.isEmpty) {
        return 'Belum ada data kos tersimpan di Firestore.';
      }

      final rows = snap.docs.map((doc) {
        final d = doc.data();
        final nama = d['name'] ?? d['nama'] ?? 'Kos';
        final harga = d['price'] ?? d['harga'] ?? '-';
        final lokasi = d['address'] ?? d['alamat'] ?? d['lokasi'] ?? 'Medan';
        final status = d['status'] ?? d['availability'] ?? '-';
        return '- $nama | Harga: $harga | Lokasi: $lokasi | Status: $status';
      }).join('\n');

      return 'Ringkasan data kos di database:\n$rows';
    } catch (_) {
      return 'Data kos tidak dapat dimuat saat ini.';
    }
  }

  Future<String> _fetchGeminiReply({
    required String prompt,
    required bool isOwner,
    required List<_ChatMessage> history,
  }) async {
    final apiKey = dotenv.maybeGet('GEMINI_API_KEY')?.trim() ?? '';
    final envModel = dotenv.maybeGet('GEMINI_MODEL')?.trim() ?? '';
    final model = envModel.isNotEmpty ? envModel : 'gemini-3.5-flash-lite';

    if (apiKey.isEmpty || apiKey.startsWith('AIzaSy_GANTI')) {
      throw Exception('GEMINI_API_KEY belum diatur di file .env');
    }

    final kostSummary = await _buildKostSummary();
    final roleContext = isOwner
        ? 'Pengguna saat ini berperan sebagai Pemilik Kos (Owner). Bantu mereka seputar tambah/edit katalog kos, status ketersediaan (Tersedia/Penuh), kategori, dan peta lokasi.'
        : 'Pengguna saat ini berperan sebagai Pencari Kos (mahasiswa/penyewa). Bantu mereka seputar cari kos di Medan/sekitar USU, kisaran harga, fitur peta, simpan favorit, dan menghubungi pemilik kos.';
    final ownerContext =
    widget.ownerName != null && widget.ownerName!.isNotEmpty
        ? 'Nama pemilik kos terkait: ${widget.ownerName}.'
        : '';

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey',
    );

    final contents = List.of([
      for (final m in history.skip(1))
        {
          'role': m.isUser ? 'user' : 'model',
          'parts': [
            {'text': m.text},
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': prompt},
        ],
      },
    ]);

    final Map<String, dynamic> body = {
      'systemInstruction': {
        'parts': [
          {
            'text':
            'Kamu adalah asisten AI resmi aplikasi Finding Kost. Jawab dalam bahasa Indonesia yang jelas, ramah, dan ringkas. '
                'PENTING: Jangan gunakan format Markdown seperti tanda bintang ganda (**), tanda bintang tunggal (*), pagar (#), atau backtick (`). Tulis teks polos saja, dan jika membuat daftar gunakan tanda strip (-) dengan spasi. '
                '$roleContext $ownerContext\n\n$kostSummary',
          },
        ],
      },
      'contents': contents,
      'generationConfig': {
        'maxOutputTokens': 600,
      },
    };

    final res = await http
        .post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    )
        .timeout(const Duration(seconds: 25));

    if (res.statusCode != 200) {
      String msg = 'Gagal menghubungi Gemini API';
      try {
        final err = jsonDecode(res.body);
        if (err is Map<String, dynamic>) {
          msg = err['error']?['message']?.toString() ?? msg;
        }
      } catch (_) {}
      throw Exception('$msg (${res.statusCode})');
    }

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    final firstCandidate = candidates?.isNotEmpty == true
        ? candidates!.first as Map<String, dynamic>?
        : null;
    final content = firstCandidate?['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    final reply = parts
        ?.map((p) =>
    (p is Map<String, dynamic> ? p['text'] : '')?.toString() ?? '')
        .join()
        .trim();

    if (reply == null || reply.isEmpty) {
      throw Exception('Respons AI kosong');
    }

    return _cleanAiText(reply);
  }

  Future<void> _sendMessage([String? suggestedMessage]) async {
    if (_isSending) return;

    final text = (suggestedMessage ?? _controller.text).trim();
    if (text.isEmpty) return;

    final isOwner = context.read<AppState>().isOwner;
    final historyBeforeSend = List<_ChatMessage>.from(_messages);

    if (suggestedMessage == null) {
      _controller.clear();
    }

    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true));
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final reply = await _fetchGeminiReply(
        prompt: text,
        isOwner: isOwner,
        history: historyBeforeSend,
      );

      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage(text: reply, isUser: false));
      });
    } catch (e) {
      if (!mounted) return;
      final errText = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        _messages.add(
          _ChatMessage(
            text: 'Maaf, terjadi kendala saat menghubungi Gemini AI: $errText',
            isUser: false,
          ),
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
        _scrollToBottom();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isOwner = context.watch<AppState>().isOwner;

    final String appBarTitle = widget.ownerName != null
        ? 'Chat Pemilik'
        : (isOwner ? 'Asisten aplikasi Kost' : 'Asisten Finding Kost');

    return Scaffold(
      appBar: AppBar(
        title: Text(appBarTitle),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(18),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final displayText =
                message.isUser ? message.text : _cleanAiText(message.text);

                return Align(
                  alignment: message.isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 320),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: message.isUser
                          ? colors.primary
                          : colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      displayText,
                      style: TextStyle(
                        color: message.isUser
                            ? colors.onPrimary
                            : colors.onSurface,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isSending)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Sedang membalas...',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          if (_messages.length == 1 && !_isSending)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: isOwner
                    ? [
                  ActionChip(
                    label: const Text('Cara tambah kos baru'),
                    onPressed: () => _sendMessage('Cara tambah kos baru'),
                  ),
                  ActionChip(
                    label: const Text('Cara ubah status penuh/tersedia'),
                    onPressed: () =>
                        _sendMessage('Cara ubah status penuh'),
                  ),
                ]
                    : [
                  ActionChip(
                    label: const Text('Kos di bawah 1 juta'),
                    onPressed: () =>
                        _sendMessage('Cari kos di bawah 1 juta'),
                  ),
                  ActionChip(
                    label: const Text('Cara buka di Google Maps'),
                    onPressed: () =>
                        _sendMessage('Cara buka di Google Maps'),
                  ),
                  ActionChip(
                    label: const Text('Cara hubungi pemilik'),
                    onPressed: () =>
                        _sendMessage('Cara hubungi pemilik'),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('chat-input'),
                    controller: _controller,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: const InputDecoration(
                      hintText: 'Tulis pertanyaan...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  key: const Key('chat-send'),
                  tooltip: 'Kirim pesan',
                  onPressed: _isSending ? null : () => _sendMessage(),
                  icon: const Icon(Icons.arrow_upward_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({required this.text, required this.isUser});

  final String text;
  final bool isUser;
}