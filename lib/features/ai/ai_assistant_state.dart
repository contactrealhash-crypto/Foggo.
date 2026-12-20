import 'package:flutter/foundation.dart';

enum AiMessageRole {
  user,
  assistant,
}

@immutable
class AiMessage {
  const AiMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final AiMessageRole role;
  final String content;
  final DateTime createdAt;
}

typedef AiAssistantSendCallback = Future<String> Function(
  String prompt,
  List<AiMessage> history,
);

class AiAssistantController extends ChangeNotifier {
  AiAssistantController({
    required AiAssistantSendCallback onSend,
    List<AiMessage>? initialMessages,
    this.disclaimer = defaultDisclaimer,
  })  : _onSend = onSend,
        _messages = List<AiMessage>.from(initialMessages ?? const <AiMessage>[]);

  static const String defaultDisclaimer =
      'FOGGO AI does not currently search or access your private files. '
      'Responses are general-purpose only.';

  final AiAssistantSendCallback _onSend;
  final String disclaimer;
  final List<AiMessage> _messages;

  bool _isLoading = false;
  String? _errorMessage;
  String? _lastFailedPrompt;
  int _idCounter = 0;
  bool _isDisposed = false;

  List<AiMessage> get messages => List<AiMessage>.unmodifiable(_messages);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get lastFailedPrompt => _lastFailedPrompt;
  bool get canRetry => !_isLoading && _lastFailedPrompt != null;

  Future<void> sendMessage(String rawPrompt) async {
    final String prompt = rawPrompt.trim();
    if (prompt.isEmpty || _isLoading) {
      return;
    }

    final List<AiMessage> historySnapshot =
        List<AiMessage>.unmodifiable(_messages);

    _messages.add(
      AiMessage(
        id: _nextId(),
        role: AiMessageRole.user,
        content: prompt,
        createdAt: DateTime.now().toUtc(),
      ),
    );
    _errorMessage = null;
    _lastFailedPrompt = null;
    _isLoading = true;
    _notifySafely();

    await _executeSend(prompt: prompt, history: historySnapshot);
  }

  Future<void> retryLastFailed() async {
    final String? prompt = _lastFailedPrompt;
    if (prompt == null || _isLoading) {
      return;
    }

    final List<AiMessage> historySnapshot = _messages.isNotEmpty
        ? List<AiMessage>.unmodifiable(
            _messages.sublist(0, _messages.length - 1),
          )
        : const <AiMessage>[];

    _errorMessage = null;
    _isLoading = true;
    _notifySafely();

    await _executeSend(prompt: prompt, history: historySnapshot);
  }

  void clearError() {
    if (_errorMessage == null) {
      return;
    }
    _errorMessage = null;
    _notifySafely();
  }

  void clearConversation() {
    if (_isLoading) {
      return;
    }
    _messages.clear();
    _errorMessage = null;
    _lastFailedPrompt = null;
    _notifySafely();
  }

  Future<void> _executeSend({
    required String prompt,
    required List<AiMessage> history,
  }) async {
    try {
      final String rawResponse = await _onSend(prompt, history);
      if (_isDisposed) {
        return;
      }

      final String response = rawResponse.trim();
      if (response.isEmpty) {
        _errorMessage = 'The assistant returned an empty response. Please try again.';
        _lastFailedPrompt = prompt;
      } else {
        _messages.add(
          AiMessage(
            id: _nextId(),
            role: AiMessageRole.assistant,
            content: response,
            createdAt: DateTime.now().toUtc(),
          ),
        );
        _lastFailedPrompt = null;
      }
    } catch (error) {
      if (_isDisposed) {
        return;
      }
      _errorMessage = _formatError(error);
      _lastFailedPrompt = prompt;
    } finally {
      if (!_isDisposed) {
        _isLoading = false;
        _notifySafely();
      }
    }
  }

  String _formatError(Object error) {
    final String raw = error.toString().trim();
    if (raw.isEmpty) {
      return 'Unable to reach the AI assistant right now. Please try again.';
    }
    const String exceptionPrefix = 'Exception: ';
    if (raw.startsWith(exceptionPrefix)) {
      final String stripped = raw.substring(exceptionPrefix.length).trim();
      if (stripped.isNotEmpty) {
        return stripped;
      }
    }
    return raw;
  }

  String _nextId() {
    _idCounter += 1;
    return 'ai_msg_$_idCounter';
  }

  void _notifySafely() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}