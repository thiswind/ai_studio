import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/settings.dart';

/// 接口调用失败时抛出，[message] 是给用户看的一句话。
class ApiException implements Exception {
  ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 改图结果：一张新图，加上模型附带的一句说明。
class EditResult {
  const EditResult({required this.image, required this.mime, this.note = ''});

  final Uint8List image;
  final String mime;
  final String note;
}

/// 接口地址与密钥。
typedef AiEndpoint = ({String uri, Map<String, String> headers});

/// OpenAI 兼容接口（/v1/chat/completions）的客户端。
///
/// 两种调用模式：
/// - [chat]      多模态一问一答：发文字 + 图片，收一段文字
/// - [editImage] 多模态一问一答：发文字 + 图片，收一张图
class ChatClient {
  ChatClient(this.config, {http.Client? client})
      : _client = client ?? http.Client();

  final ModelConfig config;
  final http.Client _client;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${config.apiKey}',
      };

  /// 发一段对话，返回第一段文字回答。[image] 不为空时按多模态格式发送。
  Future<String> chat({
    required String model,
    required String prompt,
    Uint8List? image,
    String imageMime = 'image/jpeg',
    Duration timeout = const Duration(seconds: 90),
  }) async {
    final text = await _ask(model, prompt, image, imageMime, timeout);
    if (text.isEmpty) {
      throw ApiException('模型没有返回文字，换个模型试试');
    }
    return text;
  }

  /// 同 [chat]，但把回答里夹带的图片解出来（模型以 data URL 形式输出）。
  Future<EditResult> editImage({
    required String model,
    required String prompt,
    required Uint8List image,
    String imageMime = 'image/jpeg',
    Duration timeout = const Duration(seconds: 150),
  }) async {
    final text = await _ask(model, prompt, image, imageMime, timeout);
    final match = _dataUrl.firstMatch(text);
    if (match == null) {
      throw ApiException('模型没有返回图片，请确认这个模型支持图像输出');
    }
    return EditResult(
      image: base64Decode(match.group(2)!),
      mime: 'image/${match.group(1)}',
      note: _cleanNote(text.replaceRange(match.start, match.end, '')),
    );
  }

  static final _dataUrl =
      RegExp(r'data:image/(\w+);base64,([A-Za-z0-9+/=]+)');

  /// 模型常在说明末尾留一个空的图片链接（`![image]()`），这里把它清掉。
  static String _cleanNote(String raw) {
    return raw
        .replaceAll(RegExp(r'!\[[^\]]*\]\([^)]*\)'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<String> _ask(
    String model,
    String prompt,
    Uint8List? image,
    String imageMime,
    Duration timeout,
  ) async {
    final content = <Map<String, Object>>[
      {'type': 'text', 'text': prompt},
    ];
    if (image != null) {
      content.add({
        'type': 'image_url',
        'image_url': {
          'url': 'data:$imageMime;base64,${base64Encode(image)}',
        },
      });
    }
    final body = {
      'model': model,
      'messages': [
        {'role': 'user', 'content': content},
      ],
    };
    final data = await _postJson(config.chatEndpoint, body, timeout);
    return _firstText(data);
  }

  Future<Map<String, dynamic>> _postJson(
    String uri,
    Map<String, Object?> body,
    Duration timeout,
  ) async {
    final response = await _client
        .post(
          Uri.parse(uri),
          headers: _headers,
          body: jsonEncode(body),
        )
        .timeout(timeout);
    final data = _decodeBody(response);
    if (response.statusCode != 200) {
      throw ApiException(_describeError(response.statusCode, data));
    }
    return data;
  }

  static Map<String, dynamic> _decodeBody(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // 落到下面的空 Map，交给状态码判断。
    }
    return {};
  }

  static String _firstText(Map<String, dynamic> data) {
    final choices = data['choices'];
    if (choices is! List || choices.isEmpty) return '';
    final message = (choices.first as Map)['message'];
    if (message is! Map) return '';
    final content = message['content'];
    return content is String ? content : '';
  }

  /// 把接口的错误响应翻译成给用户看的一句话。
  static String _describeError(int status, Map<String, dynamic> data) {
    final detail = _errorDetail(data);
    switch (status) {
      case 401:
      case 403:
        return '密钥不对或没有权限（$status）。请到设置页检查 API Key。$detail';
      case 404:
        return '接口地址或模型 ID 不对（404）。请到设置页检查 Base URL 与模型 ID。$detail';
      case 429:
        return '请求太频繁或额度不足（429）。稍后再试，或到设置页检查账号额度。$detail';
      case 500:
      case 502:
      case 503:
        return '服务商暂时不可用（$status）。稍后再试。$detail';
      default:
        return '请求失败（$status）。$detail';
    }
  }

  static String _errorDetail(Map<String, dynamic> data) {
    final error = data['error'];
    if (error is Map && error['message'] is String) {
      final message = error['message'] as String;
      if (message.isNotEmpty) return ' ${_clip(message)}';
    }
    if (data['message'] is String && (data['message'] as String).isNotEmpty) {
      return ' ${_clip(data['message'] as String)}';
    }
    final raw = data['raw'];
    if (raw is String && raw.isNotEmpty) return ' ${_clip(raw)}';
    return '';
  }

  static String _clip(String text) {
    final flattened = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return flattened.length <= 160 ? flattened : '${flattened.substring(0, 160)}…';
  }

  void dispose() => _client.close();
}
