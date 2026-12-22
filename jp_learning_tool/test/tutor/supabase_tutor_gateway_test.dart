import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:jp_learning_tool/features/tutor/data/tutor_gateway.dart';

abstract class _InvokeCallable {
  Future<FunctionResponse> call(
    String functionName, {
    Map<String, dynamic>? body,
  });
}

class _MockInvokeCallable extends Mock implements _InvokeCallable {}

TutorChatRequestDto _sampleRequest() {
  return const TutorChatRequestDto(
    clientTurnId: 'turn-1',
    lesson: TutorLessonContextDto(
      id: 'ja_n5_01',
      level: 'N5',
      title: 'Bài 1',
      vocab: [TutorVocabContextDto(w: '学生', r: 'がくせい', m: 'học sinh')],
      grammar: [TutorGrammarContextDto(p: 'N1はN2です', m: 'N1 là N2')],
    ),
    utterance: 'わたしが がくせいです',
  );
}

void main() {
  late _MockInvokeCallable mockInvoke;
  late SupabaseTutorGateway gateway;

  setUp(() {
    mockInvoke = _MockInvokeCallable();
    gateway = SupabaseTutorGateway(
      invokeFn: mockInvoke.call,
      timeout: const Duration(milliseconds: 100),
    );
  });

  group('SupabaseTutorGateway (REQ-07a, INV-4)', () {
    test('parses valid 200 response into TutorChatResponseDto', () async {
      when(() => mockInvoke.call('tutor-chat', body: any(named: 'body')))
          .thenAnswer(
        (_) async => FunctionResponse(
          status: 200,
          data: {
            'reply_ja': 'そうですか。がくせいですね。',
            'reading': 'そうですか。がくせいですね。',
            'translation_vi': 'Vậy à. Bạn là học sinh nhỉ.',
            'corrections': [
              {
                'wrong': 'わたしが',
                'right': 'わたしは',
                'explanation_vi': 'Chủ đề dùng は.',
              },
            ],
            'usage': {'input_tokens': 1000, 'output_tokens': 120},
            'model': 'gemini-4-hydrogen',
          },
        ),
      );

      final res = await gateway.sendTurn(_sampleRequest());
      expect(res.replyJa, 'そうですか。がくせいですね。');
      expect(res.reading, 'そうですか。がくせいですね。');
      expect(res.translationVi, 'Vậy à. Bạn là học sinh nhỉ.');
      expect(res.corrections, hasLength(1));
      expect(res.corrections.first.wrong, 'わたしが');
      expect(res.usage?.inputTokens, 1000);
      expect(res.model, 'gemini-4-hydrogen');
    });

    test('parses 200 response when optional reading and translation_vi are omitted',
        () async {
      when(() => mockInvoke.call('tutor-chat', body: any(named: 'body')))
          .thenAnswer(
        (_) async => FunctionResponse(
          status: 200,
          data: {
            'reply_ja': 'そうですか。がくせいですね。',
            'corrections': [],
          },
        ),
      );

      final res = await gateway.sendTurn(_sampleRequest());
      expect(res.replyJa, 'そうですか。がくせいですね。');
      expect(res.reading, '');
      expect(res.translationVi, '');
      expect(res.corrections, isEmpty);
    });

    test('throws invalid_response when JSON violates INV-4 schema', () async {
      when(() => mockInvoke.call('tutor-chat', body: any(named: 'body')))
          .thenAnswer(
        (_) async => FunctionResponse(
          status: 200,
          data: {
            'reply_ja': '',
            'reading': 'r',
            'translation_vi': 't',
            'corrections': [],
          },
        ),
      );

      await expectLater(
        () => gateway.sendTurn(_sampleRequest()),
        throwsA(
          isA<TutorGatewayException>()
              .having((e) => e.code, 'code', 'invalid_response'),
        ),
      );
    });

    for (final entry in <int, String>{
      400: 'invalid_request',
      401: 'unauthorized',
      429: 'upstream_rate_limited',
      502: 'upstream_invalid',
      504: 'upstream_timeout',
    }.entries) {
      test('maps HTTP ${entry.key} to ${entry.value}', () async {
        when(() => mockInvoke.call('tutor-chat', body: any(named: 'body')))
            .thenThrow(
          FunctionException(
            status: entry.key,
            details: {
              'error': {
                'code': entry.value,
                'message_vi': 'Lỗi ${entry.key}',
              },
            },
          ),
        );

        await expectLater(
          () => gateway.sendTurn(_sampleRequest()),
          throwsA(
            isA<TutorGatewayException>()
                .having((e) => e.code, 'code', entry.value)
                .having((e) => e.statusCode, 'statusCode', entry.key),
          ),
        );
      });
    }

    test('maps timeout to TutorGatewayException(code: timeout)', () async {
      when(() => mockInvoke.call('tutor-chat', body: any(named: 'body')))
          .thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        return FunctionResponse(status: 200, data: const {});
      });

      await expectLater(
        () => gateway.sendTurn(_sampleRequest()),
        throwsA(
          isA<TutorGatewayException>().having((e) => e.code, 'code', 'timeout'),
        ),
      );
    });

    test('maps SocketException to TutorGatewayException(code: network_error)',
        () async {
      when(() => mockInvoke.call('tutor-chat', body: any(named: 'body')))
          .thenThrow(const SocketException('No internet'));

      await expectLater(
        () => gateway.sendTurn(_sampleRequest()),
        throwsA(
          isA<TutorGatewayException>()
              .having((e) => e.code, 'code', 'network_error'),
        ),
      );
    });

    test('falls back safely when error code/message_vi are non-string values',
        () async {
      when(() => mockInvoke.call('tutor-chat', body: any(named: 'body')))
          .thenThrow(
        FunctionException(
          status: 502,
          details: {
            'error': {'code': 502, 'message_vi': 12345},
          },
        ),
      );

      await expectLater(
        () => gateway.sendTurn(_sampleRequest()),
        throwsA(
          isA<TutorGatewayException>()
              .having((e) => e.code, 'code', 'upstream_invalid')
              .having((e) => e.statusCode, 'statusCode', 502),
        ),
      );
    });
  });
}
