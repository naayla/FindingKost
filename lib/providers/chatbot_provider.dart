import 'package:flutter/foundation.dart';
import '../services/gemini_chat_service.dart';

class ChatbotProvider extends ChangeNotifier {
  final GeminiChatService _service = GeminiChatService();

  final List<ChatTurn> _messages = [
    ChatTurn(
      role: 'model',
      text:
      'Halo! Saya asisten AI FindingKost. Mau cari kos dekat USU, cek kisaran harga, atau tanya alur booking?',
      timestamp: DateTime.now(),
    ),
  ];

  bool _isSending = false;
  String? _errorMessage;

  List<ChatTurn> get messages => List.unmodifiable(_messages);
  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;

  Future<void> askGemini(String prompt) async {
    final cleanPrompt = prompt.trim();
    if (cleanPrompt.isEmpty || _isSending) return;

    _errorMessage = null;
    final previousHistory = List<ChatTurn>.from(_messages);

    _messages.add(
      ChatTurn(
        role: 'user',
        text: cleanPrompt,
        timestamp: DateTime.now(),
      ),
    );
    _isSending = true;
    notifyListeners();

    try {
      final reply = await _service.sendMessage(
        history: previousHistory,
        userMessage: cleanPrompt,
      );

      _messages.add(
        ChatTurn(
          role: 'model',
          text: reply,
          timestamp: DateTime.now(),
        ),
      );
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _messages.add(
        ChatTurn(
          role: 'model',
          text: 'Maaf, asisten AI sedang mengalami kendala: $_errorMessage',
          timestamp: DateTime.now(),
        ),
      );
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  void clearChat() {
    _errorMessage = null;
    _messages
      ..clear()
      ..add(
        ChatTurn(
          role: 'model',
          text: 'Percakapan direset. Ada lagi yang bisa saya bantu terkait kos?',
          timestamp: DateTime.now(),
        ),
      );
    notifyListeners();
  }
}