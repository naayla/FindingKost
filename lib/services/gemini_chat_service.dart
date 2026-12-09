import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class ChatTurn {
  final String role; // 'user' atau 'model'
  final String text;
  final DateTime timestamp;

  ChatTurn({
    required this.role,
    required this.text,
    required this.timestamp,
  });
}

class GeminiChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String get _apiKey => dotenv.maybeGet('GEMINI_API_KEY')?.trim() ?? '';

  String get _model {
    final envModel = dotenv.maybeGet('GEMINI_MODEL')?.trim() ?? '';
    return envModel.isNotEmpty ? envModel : 'gemini-3.5-flash-lite';
  }

  Future<String> _buildKostContext() async {
    try {
      final snap = await _firestore.collection('kosts').limit(15).get();
      if (snap.docs.isEmpty) {
        return 'Belum ada data kos tersimpan di database saat ini.';
      }

      final items = snap.docs.map((doc) {
        final d = doc.data();
        final nama = d['nama'] ?? d['name'] ?? 'Kos';
        final lokasi = d['alamat'] ?? d['lokasi'] ?? 'Sekitar USU Medan';
        final harga = d['harga'] ?? d['price'] ?? '-';
        final tipe = d['tipe'] ?? d['jenisKos'] ?? '-';
        return '- $nama | Lokasi: $lokasi | Harga: $harga | Tipe: $tipe';
      }).join('\n');

      return 'Data kos aktif di FindingKost:\n$items';
    } catch (_) {
      return 'Data kos sedang tidak dapat dimuat dari Firestore.';
    }
  }

  Future<String> sendMessage({
    required List<ChatTurn> history,
    required String userMessage,
  }) async {
    if (_apiKey.isEmpty || _apiKey.startsWith('AIzaSy_GANTI')) {
      throw Exception('GEMINI_API_KEY belum diisi dengan valid di file .env.');
    }

    final kostContext = await _buildKostContext();
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$_apiKey',
    );

    final formattedContents = List.of([
      for (final turn in history)
        {
          'role': turn.role == 'model' ? 'model' : 'user',
          'parts': [
            {'text': turn.text},
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': userMessage},
        ],
      },
    ]);

    final payload = {
      'systemInstruction': {
        'parts': [
          {
            'text':
            'Kamu adalah asisten AI resmi aplikasi FindingKost untuk mahasiswa dan pencari kos di sekitar Universitas Sumatera Utara (USU), Medan. '
                'Jawab dengan bahasa Indonesia yang ramah, ringkas, dan membantu seputar rekomendasi kos, estimasi harga, fasilitas, dan cara booking di aplikasi. '
                'Jika ada pertanyaan di luar konteks kos/mahasiswa, arahkan kembali secara sopan.\n\n$kostContext',
          }
        ],
      },
      'contents': formattedContents,
      'generationConfig': {
        'maxOutputTokens': 600,
      },
    };

    final response = await http
        .post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    )
        .timeout(const Duration(seconds: 25));

    if (response.statusCode != 200) {
      String errMsg = 'Gagal menghubungi Gemini API';
      try {
        final decodedErr = jsonDecode(response.body);
        if (decodedErr is Map<String, dynamic>) {
          errMsg = decodedErr['error']?['message']?.toString() ?? errMsg;
        }
      } catch (_) {}
      throw Exception('$errMsg (HTTP ${response.statusCode})');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    final firstCandidate = candidates?.isNotEmpty == true
        ? candidates!.first as Map<String, dynamic>?
        : null;
    final content = firstCandidate?['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    final replyText = parts
        ?.map((p) =>
    (p is Map<String, dynamic> ? p['text'] : '')?.toString() ?? '')
        .join()
        .trim();

    if (replyText == null || replyText.isEmpty) {
      throw Exception('Respons AI kosong.');
    }

    return replyText;
  }
}