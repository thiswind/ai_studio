import 'dart:convert';
import 'dart:typed_data';

import 'package:ai_studio/api/chat_client.dart';
import 'package:ai_studio/config/settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// 构造一个 UTF-8 编码的假响应（假响应里有中文，不能用 Latin-1）。
http.Response ok(Object body) => http.Response.bytes(utf8.encode(jsonEncode(body)), 200);

http.Response fail(int status, Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

void main() {
  const config = ModelConfig(
    baseUrl: 'https://example.com/v1',
    apiKey: 'test-key',
    visionModel: 'vision-model',
    editModel: 'edit-model',
  );

  group('看照片', () {
    test('请求体里带模型、文字和 base64 图片', () async {
      late http.Request captured;
      final client = ChatClient(
        config,
        client: MockClient((request) async {
          captured = request;
          return ok({
            'choices': [
              {
                'message': {'role': 'assistant', 'content': '一只猫'}
              }
            ]
          });
        }),
      );
      final answer = await client.chat(
        model: 'vision-model',
        prompt: '看看里面有什么',
        image: Uint8List.fromList([1, 2, 3]),
      );
      expect(answer, '一只猫');
      expect(captured.url.toString(), 'https://example.com/v1/chat/completions');
      expect(captured.headers['authorization'], 'Bearer test-key');
      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(body['model'], 'vision-model');
      final content = (body['messages'] as List).first['content'] as List;
      expect(content.first['text'], '看看里面有什么');
      expect(content.last['type'], 'image_url');
      expect(
        (content.last['image_url'] as Map)['url'],
        startsWith('data:image/jpeg;base64,'),
      );
      client.dispose();
    });

    test('密钥错误时给出可读的提示', () async {
      final client = ChatClient(
        config,
        client: MockClient((_) async => fail(
              401,
              {'error': {'message': 'invalid api key'}},
            )),
      );
      await expectLater(
        client.chat(model: 'm', prompt: 'hi'),
        throwsA(isA<ApiException>()
            .having((e) => e.message, 'message', contains('密钥'))),
      );
      client.dispose();
    });
  });

  group('改照片', () {
    test('从回答里解出图片', () async {
      final png = base64Encode([137, 80, 78, 71]);
      final client = ChatClient(
        config,
        client: MockClient((_) async => ok({
              'choices': [
                {
                  'message': {
                    'content': '改好了：\n![image](data:image/png;base64,$png)'
                  }
                }
              ]
            })),
      );
      final result = await client.editImage(
        model: 'edit-model',
        prompt: '加副眼镜',
        image: Uint8List.fromList([9, 9]),
      );
      expect(result.image.toList(), [137, 80, 78, 71]);
      expect(result.mime, 'image/png');
      expect(result.note, contains('改好了'));
      client.dispose();
    });

    test('模型没有返回图片时报错', () async {
      final client = ChatClient(
        config,
        client: MockClient((_) async => ok({
              'choices': [
                {
                  'message': {'content': '我改不了'}
                }
              ]
            })),
      );
      await expectLater(
        client.editImage(
          model: 'm',
          prompt: 'p',
          image: Uint8List.fromList([1]),
        ),
        throwsA(isA<ApiException>()
            .having((e) => e.message, 'message', contains('图片'))),
      );
      client.dispose();
    });
  });

  group('改图说明文字', () {
    test('残留的空图片链接会被清掉', () async {
      final png = base64Encode([1, 2, 3]);
      final client = ChatClient(
        config,
        client: MockClient((_) async => ok({
              'choices': [
                {
                  'message': {
                    'content': '改好了。 ![image](data:image/png;base64,$png) ![image]()'
                  }
                }
              ]
            })),
      );
      final result = await client.editImage(
        model: 'm',
        prompt: 'p',
        image: Uint8List.fromList([1]),
      );
      expect(result.note, '改好了。');
      client.dispose();
    });
  });
}
