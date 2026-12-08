import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_exception.dart';
import '../models/ai_diagnosis_constants.dart';
import '../models/ai_diagnosis_models.dart';
import '../services/ai_api_service.dart';

/// Signature for an optional injected offline analyzer (used in unit tests).
typedef OfflineAiAnalyzer = AiStructuredDiagnosis Function(
  String query, {
  List<AiAttachmentItem> attachments,
  String? deviceContext,
  bool forceKeepContext,
});

/// State controller for Smart Discovery AI multimodal diagnosis chat (`CUST-10`).
class AiDiagnosisController extends ChangeNotifier {
  AiDiagnosisController({
    AiApiService? aiService,
    bool Function()? canUseRemote,
    String? Function()? customerIdProvider,
    SharedPreferences? prefs,
    this.thinkingDelay = const Duration(milliseconds: 180),
    OfflineAiAnalyzer? offlineAnalyzer,
  }) : _aiService = aiService,
       _canUseRemote = canUseRemote,
       _customerIdProvider = customerIdProvider,
       _prefs = prefs,
       _offlineAnalyzer = offlineAnalyzer {
    _resetWelcomeThread();
  }

  static const int maxAttachments = AiDiagnosisConstants.maxAttachmentsPerTurn;
  static const String storageKey = 'servio_ai_diagnosis_queries_v1';

  final AiApiService? _aiService;
  final bool Function()? _canUseRemote;
  final String? Function()? _customerIdProvider;
  final SharedPreferences? _prefs;
  final Duration thinkingDelay;
  final OfflineAiAnalyzer? _offlineAnalyzer;

  final List<AiChatMessage> _messages = <AiChatMessage>[];
  final List<AiAttachmentItem> _pendingAttachments = <AiAttachmentItem>[];

  bool _isThinking = false;
  bool _disposed = false;
  String? _activeDeviceCategory;
  String? _attachmentLimitWarning;
  String? _activeSessionId;
  String? _fallbackNotice;
  String? _remoteErrorMessage;
  Timer? _thinkingTimer;
  Completer<void>? _pendingCompleter;
  int _idCounter = 0;
  int _consultationEpoch = 0;

  List<AiChatMessage> get messages => UnmodifiableListView(_messages);
  List<AiAttachmentItem> get pendingAttachments =>
      UnmodifiableListView(_pendingAttachments);
  bool get isThinking => _isThinking;
  String? get activeDeviceCategory => _activeDeviceCategory;
  String? get attachmentLimitWarning => _attachmentLimitWarning;
  String? get activeSessionId => _activeSessionId;
  String? get fallbackNotice => _fallbackNotice;
  String? get remoteErrorMessage => _remoteErrorMessage;
  bool get isRemoteEnabled =>
      _aiService != null && (_canUseRemote?.call() ?? true);

  static const List<String> _photoSamples = [
    'foto_kerusakan_1.jpg',
    'panel_unit_2.jpg',
    'komponen_3.jpg',
    'area_bocor_4.jpg',
  ];

  static const List<String> _videoSamples = [
    'klip_suara_mesin.mp4',
    'rekaman_pipa.mp4',
  ];

  static const List<String> _audioSamples = [
    'catatan_suara.m4a',
    'bunyi_kompresor.m4a',
  ];

  /// Adds a simulated photo, video keyframe, or voice note attachment up to [maxAttachments].
  ///
  /// Returns `false` and populates [attachmentLimitWarning] when the 8-item cap is reached.
  bool addSimulatedAttachment(AiAttachmentType type) {
    if (_pendingAttachments.length >= maxAttachments) {
      _attachmentLimitWarning =
          'Maksimal $maxAttachments lampiran per pesan';
      _safeNotify();
      return false;
    }

    _idCounter += 1;
    final index = _idCounter;
    final item = switch (type) {
      AiAttachmentType.photo => AiAttachmentItem(
        id: 'att-$index',
        name: _photoSamples[(index - 1) % _photoSamples.length],
        type: AiAttachmentType.photo,
        sourceLabel: '1.2 MB',
      ),
      AiAttachmentType.videoKeyframe => AiAttachmentItem(
        id: 'att-$index',
        name: _videoSamples[(index - 1) % _videoSamples.length],
        type: AiAttachmentType.videoKeyframe,
        sourceLabel: '0:12 · 3 Frame',
      ),
      AiAttachmentType.audio => AiAttachmentItem(
        id: 'att-$index',
        name: _audioSamples[(index - 1) % _audioSamples.length],
        type: AiAttachmentType.audio,
        sourceLabel: '0:15 · 240 KB',
      ),
    };

    _pendingAttachments.add(item);
    _attachmentLimitWarning = null;
    _safeNotify();
    return true;
  }

  /// Removes a staged attachment before sending the chat turn.
  void removePendingAttachment(String attachmentId) {
    final before = _pendingAttachments.length;
    _pendingAttachments.removeWhere((item) => item.id == attachmentId);
    if (_pendingAttachments.length != before) {
      _attachmentLimitWarning = null;
      _safeNotify();
    }
  }

  /// Clears any active attachment limit warning message.
  void clearAttachmentLimitWarning() {
    if (_attachmentLimitWarning == null) return;
    _attachmentLimitWarning = null;
    _safeNotify();
  }

  /// Sends a customer symptom message with staged attachments and produces an AI diagnosis.
  Future<void> sendMessage(
    String rawText, {
    bool isQuickReply = false,
  }) async {
    if (_isThinking || _disposed) return;
    final trimmed = rawText.trim();
    if (trimmed.isEmpty && _pendingAttachments.isEmpty) return;

    final attached = List<AiAttachmentItem>.unmodifiable(_pendingAttachments);
    final effectiveText = trimmed.isNotEmpty
        ? trimmed
        : 'Analisa ${attached.length} lampiran media kerusakan perangkat';

    _pendingAttachments.clear();
    _attachmentLimitWarning = null;

    _idCounter += 1;
    _messages.add(
      AiChatMessage(
        id: 'msg-user-$_idCounter',
        sender: AiChatSender.user,
        text: effectiveText,
        timestamp: DateTime.now(),
        attachments: attached,
      ),
    );
    unawaited(_persistSession());

    if (isRemoteEnabled) {
      return _sendRemoteMessage(
        effectiveText,
        attached: attached,
        isQuickReply: isQuickReply,
      );
    }

    if (thinkingDelay <= Duration.zero) {
      _appendDiagnosisReply(
        effectiveText,
        attached: attached,
        isQuickReply: isQuickReply,
      );
      return;
    }

    _isThinking = true;
    _safeNotify();

    final completer = Completer<void>();
    final turnEpoch = _consultationEpoch;
    _pendingCompleter = completer;
    _thinkingTimer?.cancel();
    _thinkingTimer = Timer(thinkingDelay, () {
      _thinkingTimer = null;
      _pendingCompleter = null;
      if (!_disposed && turnEpoch == _consultationEpoch) {
        _isThinking = false;
        _appendDiagnosisReply(
          effectiveText,
          attached: attached,
          isQuickReply: isQuickReply,
        );
      }
      if (!completer.isCompleted) {
        completer.complete();
      }
    });

    return completer.future;
  }

  /// Sends a follow-up quick-reply chip while preserving the active device context.
  Future<void> sendQuickReply(String prompt) {
    return sendMessage(prompt, isQuickReply: true);
  }

  /// Toggles customer feedback (`👍` / `👎`) on an assistant message, clearing when tapped again.
  void toggleFeedback(String messageId, AiFeedbackVote vote) {
    final index = _messages.indexWhere((msg) => msg.id == messageId);
    if (index < 0) return;
    final current = _messages[index];
    final nextVote = current.feedbackVote == vote ? null : vote;
    _messages[index] = nextVote == null
        ? current.copyWith(clearFeedbackVote: true)
        : current.copyWith(feedbackVote: nextVote);
    _safeNotify();

    final sessionId = _activeSessionId;
    if (isRemoteEnabled && sessionId != null && sessionId.isNotEmpty) {
      unawaited(
        _sendFeedbackSafe(
          sessionId: sessionId,
          messageId: messageId,
          feedback: nextVote,
        ),
      );
    }
  }

  /// Clears any active remote warning notice banner.
  void dismissRemoteNotice() {
    if (_remoteErrorMessage == null && _fallbackNotice == null) return;
    _remoteErrorMessage = null;
    _fallbackNotice = null;
    _safeNotify();
  }

  /// Resets the conversation back to a fresh consultation (`Konsultasi Baru`).
  void startNewConsultation() {
    _consultationEpoch += 1;
    _thinkingTimer?.cancel();
    _thinkingTimer = null;
    if (_pendingCompleter != null && !_pendingCompleter!.isCompleted) {
      _pendingCompleter!.complete();
    }
    _pendingCompleter = null;
    _isThinking = false;
    _activeDeviceCategory = null;
    _attachmentLimitWarning = null;
    _activeSessionId = null;
    _fallbackNotice = null;
    _remoteErrorMessage = null;
    _pendingAttachments.clear();
    _resetWelcomeThread();
    unawaited(_clearPersistedSession());
    _safeNotify();
  }

  /// Restores saved user prompts from `SharedPreferences` if the thread only has the welcome prompt.
  Future<void> restoreSession() async {
    if (_disposed || _messages.length > 1) return;
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      for (final item in decoded) {
        if (item is String && item.trim().isNotEmpty) {
          _idCounter += 1;
          _messages.add(
            AiChatMessage(
              id: 'msg-user-$_idCounter',
              sender: AiChatSender.user,
              text: item.trim(),
              timestamp: DateTime.now(),
            ),
          );
          _appendDiagnosisReply(
            item.trim(),
            attached: const [],
            isQuickReply: false,
          );
        }
      }
    } catch (_) {}
  }

  Future<void> _sendRemoteMessage(
    String effectiveText, {
    required List<AiAttachmentItem> attached,
    required bool isQuickReply,
  }) async {
    final turnEpoch = _consultationEpoch;
    final sessionSnapshot = _activeSessionId;
    _isThinking = true;
    _remoteErrorMessage = null;
    _safeNotify();

    try {
      final result = await _aiService!.diagnose(
        sessionId: sessionSnapshot,
        message: effectiveText,
        customerUserId: _customerIdProvider?.call(),
        attachments: attached,
      );
      if (_disposed || turnEpoch != _consultationEpoch) return;

      if (result.sessionId.isNotEmpty) {
        _activeSessionId = result.sessionId;
      }
      _fallbackNotice = result.fallbackNotice;
      _remoteErrorMessage = null;
      if (result.diagnosis.deviceCategory !=
          'Perangkat & Utilitas Rumah Tangga') {
        _activeDeviceCategory = result.diagnosis.deviceCategory;
      }

      _idCounter += 1;
      _messages.add(
        AiChatMessage(
          id: result.messageId ?? 'msg-ai-$_idCounter',
          sender: AiChatSender.assistant,
          text: result.summary,
          timestamp: DateTime.now(),
          diagnosis: result.diagnosis,
        ),
      );
      _isThinking = false;
      _safeNotify();
    } catch (error) {
      if (_disposed || turnEpoch != _consultationEpoch) return;
      _isThinking = false;
      _remoteErrorMessage = (error is ApiException && error.isNetworkError)
          ? 'Koneksi ke server AI terputus. Periksa jaringan dan coba lagi.'
          : (error is ApiException
                ? error.message
                : 'Server AI sedang sibuk. Silakan coba lagi beberapa saat.');
      _appendDiagnosisReply(
        effectiveText,
        attached: attached,
        isQuickReply: isQuickReply,
      );
    }
  }

  Future<void> _sendFeedbackSafe({
    required String sessionId,
    required String messageId,
    required AiFeedbackVote? feedback,
  }) async {
    try {
      await _aiService!.sendFeedback(
        sessionId: sessionId,
        messageId: messageId,
        feedback: feedback,
      );
    } catch (_) {
      // Best-effort telemetry; optimistic UI state stays responsive offline.
    }
  }

  Future<void> _persistSession() async {
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      final userTexts = _messages
          .where((m) => m.sender == AiChatSender.user)
          .map((m) => m.text)
          .toList(growable: false);
      await prefs.setString(storageKey, jsonEncode(userTexts));
    } catch (_) {}
  }

  Future<void> _clearPersistedSession() async {
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      await prefs.remove(storageKey);
    } catch (_) {}
  }

  void _appendDiagnosisReply(
    String effectiveText, {
    required List<AiAttachmentItem> attached,
    required bool isQuickReply,
  }) {
    final analyzer = _offlineAnalyzer;
    if (analyzer == null) {
      _idCounter += 1;
      _messages.add(
        AiChatMessage(
          id: 'msg-ai-$_idCounter',
          sender: AiChatSender.assistant,
          text: _remoteErrorMessage ??
              'Layanan Tanya AI membutuhkan koneksi ke server SERVIO.',
          timestamp: DateTime.now(),
        ),
      );
      _safeNotify();
      return;
    }

    final diagnosis = analyzer(
      effectiveText,
      attachments: attached,
      deviceContext: _activeDeviceCategory,
      forceKeepContext: isQuickReply,
    );

    if (diagnosis.deviceCategory != 'Perangkat & Utilitas Rumah Tangga') {
      _activeDeviceCategory = diagnosis.deviceCategory;
    }

    _idCounter += 1;
    _messages.add(
      AiChatMessage(
        id: 'msg-ai-$_idCounter',
        sender: AiChatSender.assistant,
        text: diagnosis.summary,
        timestamp: DateTime.now(),
        diagnosis: diagnosis,
      ),
    );
    _safeNotify();
  }

  void _resetWelcomeThread() {
    _messages
      ..clear()
      ..add(
        AiChatMessage(
          id: 'msg-welcome',
          sender: AiChatSender.assistant,
          text:
              'Halo! Saya Asisten Diagnosa AI Servio. Ceritakan keluhan perangkat atau lampirkan foto, video, dan rekaman suara untuk cek dugaan kerusakan, peringatan K3, estimasi biaya, serta rekomendasi teknisi resmi.',
          timestamp: DateTime.now(),
        ),
      );
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _thinkingTimer?.cancel();
    _thinkingTimer = null;
    if (_pendingCompleter != null && !_pendingCompleter!.isCompleted) {
      _pendingCompleter!.complete();
    }
    _pendingCompleter = null;
    super.dispose();
  }
}
