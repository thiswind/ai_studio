import 'package:ai_studio/config/settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('接口地址拼接', () {
    test('Base URL 带 /v1 时原样使用', () {
      const c = ModelConfig(baseUrl: 'https://example.com/v1');
      expect(c.chatEndpoint, 'https://example.com/v1/chat/completions');
      expect(c.musicSubmitEndpoint, 'https://example.com/suno/submit/music');
      expect(c.musicFetchEndpoint('t1'), 'https://example.com/suno/fetch/t1');
    });

    test('Base URL 不带 /v1 时自动补上', () {
      const c = ModelConfig(baseUrl: 'https://example.com');
      expect(c.chatEndpoint, 'https://example.com/v1/chat/completions');
      expect(c.musicSubmitEndpoint, 'https://example.com/suno/submit/music');
    });

    test('结尾多余的斜杠会被去掉', () {
      const c = ModelConfig(baseUrl: 'https://example.com/v1/');
      expect(c.chatEndpoint, 'https://example.com/v1/chat/completions');
    });
  });

  group('是否已配置', () {
    test('地址和密钥都填了才算就绪', () {
      // 出厂 baseUrl 预填了演示站点，所以「未就绪」要显式把地址清空来表达。
      expect(const ModelConfig(baseUrl: '').isReady, isFalse);
      expect(const ModelConfig().isReady, isFalse);
      expect(const ModelConfig(baseUrl: '', apiKey: 'k').isReady, isFalse);
      expect(const ModelConfig(baseUrl: 'https://a.com', apiKey: 'k').isReady, isTrue);
    });
  });
}
