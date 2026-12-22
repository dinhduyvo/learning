import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Structured error thrown by [TutorGateway] on HTTP, timeout, network,
/// or schema-validation failures (REQ-07a, INV-4).
class TutorGatewayException implements Exception {
  final String code;
  final String messageVi;
  final int? statusCode;

  const TutorGatewayException({
    required this.code,
    required this.messageVi,
    this.statusCode,
  });

  bool get isRetryable =>
      code == 'upstream_rate_limited' ||
      code == 'upstream_invalid' ||
      code == 'upstream_timeout' ||
      code == 'timeout' ||
      code == 'network_error';

  @override
  String toString() =>
      'TutorGatewayException(code: $code, statusCode: $statusCode, messageVi: $messageVi)';
}

class TutorVocabContextDto {
  final String w;
  final String r;
  final String m;

  const TutorVocabContextDto({
    required this.w,
    required this.r,
    required this.m,
  });

  Map<String, dynamic> toJson() => {'w': w, 'r': r, 'm': m};
}

class TutorGrammarContextDto {
  final String p;
  final String m;

  const TutorGrammarContextDto({
    required this.p,
    required this.m,
  });

  Map<String, dynamic> toJson() => {'p': p, 'm': m};
}

class TutorLessonContextDto {
  final String id;
  final String level;
  final String title;
  final List<TutorVocabContextDto> vocab;
  final List<TutorGrammarContextDto> grammar;

  const TutorLessonContextDto({
    required this.id,
    required this.level,
    required this.title,
    required this.vocab,
    required this.grammar,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'level': level,
        'title': title,
        'vocab': vocab.map((e) => e.toJson()).toList(growable: false),
        'grammar': grammar.map((e) => e.toJson()).toList(growable: false),
      };
}

class TutorScenarioContextDto {
  final String? situationVi;
  final String? expectedLine;
  final String? partnerNextLine;

  const TutorScenarioContextDto({
    this.situationVi,
    this.expectedLine,
    this.partnerNextLine,
  });

  Map<String, dynamic> toJson() => {
        if (situationVi != null) 'situation_vi': situationVi,
        if (expectedLine != null) 'expected_line': expectedLine,
        if (partnerNextLine != null) 'partner_next_line': partnerNextLine,
      };
}

class TutorHistoryItemDto {
  final String role; // 'learner' | 'tutor'
  final String text;

  const TutorHistoryItemDto({
    required this.role,
    required this.text,
  });

  Map<String, dynamic> toJson() => {'role': role, 'text': text};
}

class TutorChatRequestDto {
  final String clientTurnId;
  final TutorLessonContextDto lesson;
  final TutorScenarioContextDto? scenario;
  final String summary;
  final List<TutorHistoryItemDto> history;
  final String utterance;

  const TutorChatRequestDto({
    required this.clientTurnId,
    required this.lesson,
    this.scenario,
    this.summary = '',
    this.history = const [],
    required this.utterance,
  });

  Map<String, dynamic> toJson() => {
        'client_turn_id': clientTurnId,
        'lesson': lesson.toJson(),
        if (scenario != null) 'scenario': scenario!.toJson(),
        if (summary.isNotEmpty) 'summary': summary,
        'history': history.map((e) => e.toJson()).toList(growable: false),
        'utterance': utterance,
      };
}

class TutorCorrectionDto {
  final String wrong;
  final String right;
  final String explanationVi;

  const TutorCorrectionDto({
    required this.wrong,
    required this.right,
    required this.explanationVi,
  });

  factory TutorCorrectionDto.fromJson(Map<String, dynamic> json) {
    final wrong = json['wrong'];
    final right = json['right'];
    final explanationVi = json['explanation_vi'];
    if (wrong is! String || right is! String || explanationVi is! String) {
      throw const TutorGatewayException(
        code: 'invalid_response',
        messageVi: 'Phản hồi sửa lỗi từ AI không đúng định dạng.',
      );
    }
    return TutorCorrectionDto(
      wrong: wrong,
      right: right,
      explanationVi: explanationVi,
    );
  }

  Map<String, dynamic> toJson() => {
        'wrong': wrong,
        'right': right,
        'explanation_vi': explanationVi,
      };
}

class TutorUsageDto {
  final int inputTokens;
  final int outputTokens;

  const TutorUsageDto({
    required this.inputTokens,
    required this.outputTokens,
  });

  factory TutorUsageDto.fromJson(Map<String, dynamic> json) {
    final input = json['input_tokens'];
    final output = json['output_tokens'];
    return TutorUsageDto(
      inputTokens: input is int ? input : 0,
      outputTokens: output is int ? output : 0,
    );
  }
}

class TutorChatResponseDto {
  final String replyJa;
  final String reading;
  final String translationVi;
  final List<TutorCorrectionDto> corrections;
  final TutorUsageDto? usage;
  final String? model;

  const TutorChatResponseDto({
    required this.replyJa,
    required this.reading,
    required this.translationVi,
    required this.corrections,
    this.usage,
    this.model,
  });

  /// Validates INV-4 required fields (`reply_ja`, `corrections[]`).
  /// `reading` and `translation_vi` are optional to save AI output tokens.
  factory TutorChatResponseDto.fromJson(dynamic raw) {
    if (raw is! Map<String, dynamic>) {
      throw const TutorGatewayException(
        code: 'invalid_response',
        messageVi: 'Phản hồi từ AI không phải JSON hợp lệ.',
      );
    }

    final replyJa = raw['reply_ja'];
    final reading = raw['reading'];
    final translationVi = raw['translation_vi'];
    final correctionsRaw = raw['corrections'];

    if (replyJa is! String ||
        replyJa.trim().isEmpty ||
        (reading != null && reading is! String) ||
        (translationVi != null && translationVi is! String) ||
        correctionsRaw is! List) {
      throw const TutorGatewayException(
        code: 'invalid_response',
        messageVi: 'Phản hồi từ AI thiếu trường bắt buộc.',
      );
    }

    final corrections = <TutorCorrectionDto>[];
    for (final item in correctionsRaw) {
      if (item is! Map<String, dynamic>) {
        throw const TutorGatewayException(
          code: 'invalid_response',
          messageVi: 'Phản hồi sửa lỗi từ AI không đúng định dạng.',
        );
      }
      corrections.add(TutorCorrectionDto.fromJson(item));
    }

    final usageRaw = raw['usage'];
    final modelRaw = raw['model'];

    return TutorChatResponseDto(
      replyJa: replyJa,
      reading: reading is String ? reading : '',
      translationVi: translationVi is String ? translationVi : '',
      corrections: corrections,
      usage: usageRaw is Map<String, dynamic>
          ? TutorUsageDto.fromJson(usageRaw)
          : null,
      model: modelRaw is String ? modelRaw : null,
    );
  }
}

/// Abstract gateway for calling the `tutor-chat` Edge Function.
abstract interface class TutorGateway {
  Future<TutorChatResponseDto> sendTurn(TutorChatRequestDto request);
}

typedef TutorInvokeFn = Future<FunctionResponse> Function(
  String functionName, {
  Map<String, dynamic>? body,
});

/// Production [TutorGateway] calling Supabase Edge Function `tutor-chat`
/// with a 10-second timeout, strict schema validation (INV-4), and
/// structured error mapping (REQ-07a).
class SupabaseTutorGateway implements TutorGateway {
  static const String functionName = 'tutor-chat';
  static const Duration defaultTimeout = Duration(seconds: 10);

  final TutorInvokeFn _invokeFn;
  final Duration timeout;

  SupabaseTutorGateway({
    SupabaseClient? client,
    TutorInvokeFn? invokeFn,
    this.timeout = defaultTimeout,
  }) : _invokeFn = invokeFn ??
            ((name, {body}) {
              final c = client ?? Supabase.instance.client;
              return c.functions.invoke(name, body: body);
            });

  @override
  Future<TutorChatResponseDto> sendTurn(TutorChatRequestDto request) async {
    try {
      final response = await _invokeFn(
        functionName,
        body: request.toJson(),
      ).timeout(timeout);

      if (response.status != 200) {
        throw _mapErrorStatus(response.status, response.data);
      }

      return TutorChatResponseDto.fromJson(response.data);
    } on TutorGatewayException {
      rethrow;
    } on TimeoutException {
      throw const TutorGatewayException(
        code: 'timeout',
        messageVi: 'Hết thời gian chờ phản hồi từ AI (quá 10 giây).',
      );
    } on FunctionException catch (e) {
      throw _mapErrorStatus(e.status, e.details);
    } on SocketException {
      throw const TutorGatewayException(
        code: 'network_error',
        messageVi: 'Không có kết nối mạng. Câu này cần mạng để hỏi AI.',
      );
    } catch (e) {
      throw TutorGatewayException(
        code: 'network_error',
        messageVi: 'Lỗi kết nối tới dịch vụ AI: $e',
      );
    }
  }

  TutorGatewayException _mapErrorStatus(int status, dynamic data) {
    String? serverCode;
    String? serverMessage;
    if (data is Map<String, dynamic>) {
      final errObj = data['error'];
      if (errObj is Map<String, dynamic>) {
        final rawCode = errObj['code'];
        final rawMsg = errObj['message_vi'];
        serverCode = rawCode is String ? rawCode : null;
        serverMessage = rawMsg is String ? rawMsg : null;
      } else {
        final rawCode = data['code'];
        final rawMsg = data['message_vi'];
        serverCode = rawCode is String ? rawCode : null;
        serverMessage = rawMsg is String ? rawMsg : null;
      }
    }

    switch (status) {
      case 400:
        return TutorGatewayException(
          code: serverCode ?? 'invalid_request',
          statusCode: 400,
          messageVi: serverMessage ?? 'Yêu cầu gửi lên AI không hợp lệ.',
        );
      case 401:
        return TutorGatewayException(
          code: serverCode ?? 'unauthorized',
          statusCode: 401,
          messageVi:
              serverMessage ?? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        );
      case 429:
        return TutorGatewayException(
          code: serverCode ?? 'upstream_rate_limited',
          statusCode: 429,
          messageVi: serverMessage ?? 'AI đang bận, vui lòng thử lại sau.',
        );
      case 502:
        return TutorGatewayException(
          code: serverCode ?? 'upstream_invalid',
          statusCode: 502,
          messageVi: serverMessage ?? 'AI trả về dữ liệu không hợp lệ. Vui lòng thử lại.',
        );
      case 504:
        return TutorGatewayException(
          code: serverCode ?? 'upstream_timeout',
          statusCode: 504,
          messageVi: serverMessage ?? 'AI phản hồi quá chậm. Vui lòng thử lại.',
        );
      default:
        return TutorGatewayException(
          code: serverCode ?? 'unknown',
          statusCode: status,
          messageVi: serverMessage ?? 'Lỗi máy chủ AI (mã $status).',
        );
    }
  }
}
