import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../api/chat_client.dart' show ApiException;
import '../config/settings.dart';

/// 一首生成好的歌。
class Song {
  const Song({
    required this.title,
    required this.duration,
    required this.audioUrl,
    this.coverUrl = '',
  });

  final String title;
  final int duration;
  final String audioUrl;
  final String coverUrl;

  String get durationLabel {
    final minutes = duration ~/ 60;
    final seconds = (duration % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

/// 作曲任务当前处在哪个阶段。
enum SongPhase { queued, running, done, failed }

/// 作曲接口的客户端。接口不是 OpenAI 格式，所以要单独写一个客户端。
///
/// 这是「异步任务」模式：[submit] 提交后立刻拿到任务号，
/// 再用 [poll] 反复查进度，直到任务完成。
class MusicClient {
  MusicClient(this.config, {http.Client? client})
      : _client = client ?? http.Client();

  final ModelConfig config;
  final http.Client _client;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${config.apiKey}',
      };

  /// 提交作曲任务，返回任务号。歌名交给模型自己起。
  Future<String> submit({
    required String prompt,
    String style = 'pop',
  }) async {
    final body = {
      'prompt': prompt,
      'tags': style,
      'mv': 'chirp-v6',
    };
    final data = await _request(
      'POST',
      config.musicSubmitEndpoint,
      body,
      const Duration(seconds: 30),
    );
    final taskId = data['data'];
    if (taskId is! String || taskId.isEmpty) {
      throw ApiException('作曲接口没有返回任务号，请检查 Base URL 与模型 ID');
    }
    return taskId;
  }

  /// 查一次进度。
  Future<SongTask> poll(String taskId) async {
    final data = await _request(
      'GET',
      config.musicFetchEndpoint(taskId),
      null,
      const Duration(seconds: 20),
    );
    final task = data['data'];
    if (task is! Map) {
      throw ApiException('作曲接口返回的内容看不懂，请稍后再试');
    }
    return SongTask.fromJson(task);
  }

  /// 提交后自动轮询到结束：每次有进展就调用 [onProgress]。
  Future<SongTask> run({
    required String prompt,
    required String style,
    required void Function(SongTask task) onProgress,
    Duration interval = const Duration(seconds: 4),
    Duration overallTimeout = const Duration(seconds: 240),
  }) async {
    final taskId = await submit(prompt: prompt, style: style);
    final watch = Stopwatch()..start();
    while (watch.elapsed < overallTimeout) {
      final task = await poll(taskId);
      onProgress(task);
      if (task.phase == SongPhase.done || task.phase == SongPhase.failed) {
        return task;
      }
      await Future<void>.delayed(interval);
    }
    throw ApiException('等太久了，任务还没有完成。稍后到作曲页重试');
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String uri,
    Map<String, Object?>? body,
    Duration timeout,
  ) async {
    final request = http.Request(method, Uri.parse(uri))
      ..headers.addAll(_headers);
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final response = await _client.send(request).timeout(timeout);
    final bytes = await response.stream.toBytes();
    final text = utf8.decode(bytes, allowMalformed: true);
    final data = _decode(text);
    final status = response.statusCode;
    if (status != 200) {
      throw ApiException(ChatClientError.describe(status, data, text));
    }
    // 这个接口用 code 字段表示结果："success" 或 200 是成功，其余都算失败。
    final code = data['code'];
    final failed = code != null &&
        code != 'success' &&
        code != 200 &&
        code != 0 &&
        code != '200' &&
        code != '0';
    if (failed) {
      final message = (data['message'] as String?) ?? '';
      throw ApiException(
        message.isNotEmpty ? '作曲接口报错：$message' : '作曲接口报错（code=$code）',
      );
    }
    return data;
  }

  static Map<String, dynamic> _decode(String text) {
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // 不是 JSON，交给调用处按状态码处理。
    }
    return {};
  }

  void dispose() => _client.close();
}

/// 一次作曲任务的快照。
class SongTask {
  const SongTask({
    required this.phase,
    required this.progress,
    required this.songs,
    this.error = '',
  });

  factory SongTask.fromJson(Map<dynamic, dynamic> json) {
    final phase = _phaseOf(json['status']);
    final rawSongs = json['data'];
    final songs = <Song>[];
    if (rawSongs is List) {
      for (final item in rawSongs) {
        if (item is! Map) continue;
        final audio = item['cld2AudioUrl'] ?? item['audio_url'];
        if (audio is! String || audio.isEmpty) continue;
        songs.add(Song(
          title: (item['title'] as String?) ?? '未命名',
          duration: _toInt(item['duration']) ?? 0,
          audioUrl: audio,
          coverUrl: (item['cld2ImageUrl'] as String?) ?? '',
        ));
      }
    }
    return SongTask(
      phase: phase,
      progress: _progressOf(json['progress']),
      songs: songs,
      error: (json['error'] as String?) ?? '',
    );
  }

  static final _phaseNames = <String, SongPhase>{
    'SUBMITTED': SongPhase.queued,
    'RUNNING': SongPhase.running,
    'SUCCESS': SongPhase.done,
    'FAILURE': SongPhase.failed,
  };

  static SongPhase _phaseOf(Object? status) {
    if (status is! String) return SongPhase.running;
    return _phaseNames[status.toUpperCase()] ?? SongPhase.running;
  }

  /// 进度是 `"35%"` 这样的字符串，转成 0 到 1 的小数。
  static double _progressOf(Object? progress) {
    if (progress is num) return (progress / 100).clamp(0, 1);
    if (progress is! String) return 0;
    final digits = progress.replaceAll(RegExp(r'[^\d.]'), '');
    final value = double.tryParse(digits);
    if (value == null) return 0;
    return (value / 100).clamp(0, 1);
  }

  static int? _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse('${value ?? ''}');
  }

  final SongPhase phase;
  final double progress;
  final List<Song> songs;
  final String error;

  bool get isDone => phase == SongPhase.done;
  bool get isFailed => phase == SongPhase.failed;
}

/// 把状态码翻译成给用户看的一句话。作曲接口与对话接口共用这套说法。
class ChatClientError {
  static String describe(int status, Map<String, dynamic> data, String raw) {
    final message = data['message'];
    final detail = message is String && message.isNotEmpty
        ? message
        : (data['msg'] as String? ?? '');
    switch (status) {
      case 401:
      case 403:
        return '密钥不对或没有权限（$status）。请到设置页检查 API Key';
      case 404:
        return '接口地址不对（404）。请到设置页检查 Base URL';
      case 429:
        return '请求太频繁或额度不足（429）。稍后再试';
      case 500:
      case 502:
      case 503:
        return '服务商暂时不可用（$status）。稍后再试';
      default:
        if (detail.isNotEmpty) return '请求失败（$status）：$detail';
        return '请求失败（$status）';
    }
  }
}
