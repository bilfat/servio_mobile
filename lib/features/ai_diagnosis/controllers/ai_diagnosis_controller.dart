import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/mock/mock_ai_diagnosis.dart';
import '../models/ai_diagnosis_models.dart';

/// State controller for Smart Discovery AI multimodal diagnosis chat (`CUST-10`).
class AiDiagnosisController extends ChangeNotifier {
  AiDiagnosisController({
    this.thinkingDelay = const Duration(milliseconds: 180),
  }) {
    _resetWelcomeThread();
  }

  static const int maxAttachments = MockAiDiagnosis.maxAttachmentsPerTurn;
  static const String storageKey = 'servio_ai_diagnosis_queries_v1';

  final Duration thinkingDelay;

  final List<AiChatMessage> _messages = <AiChatMessage>[];
  final List<AiAttachmentItem> _pendingAttachments = <AiAttachmentItem>[];

  bool _isThinking = false;
  bool _disposed = false;
  String? _activeDeviceCategory;
  String? _attachmentLimitWarning;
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
    if (current.feedbackVote == vote) {
      _messages[index] = current.copyWith(clearFeedbackVote: true);
    } else {
      _messages[index] = current.copyWith(feedbackVote: vote);
    }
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
    _pendingAttachments.clear();
    _resetWelcomeThread();
    unawaited(_clearPersistedSession());
    _safeNotify();
  }

  /// Restores saved user prompts from `SharedPreferences` if the thread only has the welcome prompt.
  Future<void> restoreSession() async {
    if (_disposed || _messages.length > 1) return;
    final prefs = await SharedPreferences.getInstance();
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

  Future<void> _persistSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userTexts = _messages
          .where((m) => m.sender == AiChatSender.user)
          .map((m) => m.text)
          .toList(growable: false);
      await prefs.setString(storageKey, jsonEncode(userTexts));
    } catch (_) {}
  }

  Future<void> _clearPersistedSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(storageKey);
    } catch (_) {}
  }

  void _appendDiagnosisReply(
    String effectiveText, {
    required List<AiAttachmentItem> attached,
    required bool isQuickReply,
  }) {
    final diagnosis = MockAiDiagnosis.analyzeSymptom(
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
