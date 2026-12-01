import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 模型配置。
///
/// 四项：
/// - [baseUrl]     接口基础地址（Base URL）。出厂预填课堂演示用的站点，可以改。
/// - [apiKey]      身份凭证（API Key）。**出厂为空**，由使用者自己填；代码里不内置任何密钥。
/// - [visionModel] 用于「看照片」的多模态模型 ID
/// - [editModel]   用于「改照片」的图像输出模型 ID
@immutable
class ModelConfig {
  const ModelConfig({
    this.baseUrl = kDefaultBaseUrl,
    this.apiKey = '',
    this.visionModel = kDefaultVisionModel,
    this.editModel = kDefaultEditModel,
  });

  /// 课堂演示用的站点（OpenAI 兼容接口）。换别家只改这里和下面两个模型 ID。
  static const kDefaultBaseUrl = 'https://apinexus.pro/v1';
  static const kDefaultVisionModel = 'gemini-3.5-flash';
  static const kDefaultEditModel = 'gemini-3.1-flash-image';

  static const baseUrlKey = 'base_url';
  static const apiKeyKey = 'api_key';
  static const visionModelKey = 'vision_model';
  static const editModelKey = 'edit_model';

  final String baseUrl;
  final String apiKey;
  final String visionModel;
  final String editModel;

  bool get isReady => baseUrl.trim().isNotEmpty && apiKey.trim().isNotEmpty;

  /// 对话接口（OpenAI 兼容格式）。用户填的 Base URL 带 /v1 或不带都能正确拼出。
  String get chatEndpoint => '${_withV1(baseUrl)}/chat/completions';

  /// 作曲接口不在 /v1 下面，而在站点根上。
  String get musicSubmitEndpoint => '${_siteRoot(baseUrl)}/suno/submit/music';

  String musicFetchEndpoint(String taskId) =>
      '${_siteRoot(baseUrl)}/suno/fetch/$taskId';

  /// 去掉结尾斜杠；没写 /v1 就补上。
  static String _withV1(String raw) {
    final s = _siteRoot(raw);
    return s.endsWith('/v1') ? s : '$s/v1';
  }

  /// 站点根：去掉结尾斜杠与 /v1。
  static String _siteRoot(String raw) {
    var s = raw.trim();
    s = s.replaceFirst(RegExp(r'/+$'), '');
    if (s.endsWith('/v1')) s = s.substring(0, s.length - 3);
    return s.replaceFirst(RegExp(r'/+$'), '');
  }

  ModelConfig copyWith({
    String? baseUrl,
    String? apiKey,
    String? visionModel,
    String? editModel,
  }) {
    return ModelConfig(
      baseUrl: baseUrl ?? this.baseUrl,
      apiKey: apiKey ?? this.apiKey,
      visionModel: visionModel ?? this.visionModel,
      editModel: editModel ?? this.editModel,
    );
  }

  /// 从本地存储读出配置；没填过的项用出厂默认值。
  static Future<ModelConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    const d = ModelConfig();
    return ModelConfig(
      baseUrl: prefs.getString(baseUrlKey) ?? d.baseUrl,
      apiKey: prefs.getString(apiKeyKey) ?? '',
      visionModel: prefs.getString(visionModelKey) ?? d.visionModel,
      editModel: prefs.getString(editModelKey) ?? d.editModel,
    );
  }

  /// 写回本地存储。
  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(baseUrlKey, baseUrl.trim());
    await prefs.setString(apiKeyKey, apiKey.trim());
    await prefs.setString(visionModelKey, visionModel.trim());
    await prefs.setString(editModelKey, editModel.trim());
  }
}
