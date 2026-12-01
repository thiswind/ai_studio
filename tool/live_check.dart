// 开发期自检：用真实接口各跑一次三个例子，确认客户端代码与线上一致。
//
// 用法（密钥从环境变量读，不写进仓库；没有密钥时自动跳过）：
//   LIVE_API_KEY=... LIVE_BASE_URL=https://example.com/v1 \
//   LIVE_VISION_MODEL=... LIVE_EDIT_MODEL=... LIVE_CHECK_IMAGE=/路径/图.jpg \
//   flutter test tool/live_check.dart
import 'dart:io';

import 'package:ai_studio/api/chat_client.dart';
import 'package:ai_studio/api/music_client.dart';
import 'package:ai_studio/config/settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('三个例子各真实调用一次', () async {
    final config = ModelConfig(
      baseUrl: Platform.environment['LIVE_BASE_URL'] ?? '',
      apiKey: Platform.environment['LIVE_API_KEY'] ?? '',
      visionModel: Platform.environment['LIVE_VISION_MODEL'] ?? '',
      editModel: Platform.environment['LIVE_EDIT_MODEL'] ?? '',
    );
    final imagePath = Platform.environment['LIVE_CHECK_IMAGE'] ?? '';
    if (!config.isReady || imagePath.isEmpty) {
      markTestSkipped('没有配置密钥，跳过真实调用');
      return;
    }
    final image = File(imagePath).readAsBytesSync();

    final chat = ChatClient(config);
    final watch = Stopwatch()..start();
    stdout.writeln('[1/3] 看照片 ...');
    final answer = await chat.chat(
      model: config.visionModel,
      prompt: '看看这张照片里有什么。用中文，先一句话说整体，再分三四条说细节。',
      image: image,
    );
    stdout.writeln('      用时 ${watch.elapsed.inSeconds}s\n$answer\n');
    watch.reset();

    stdout.writeln('[2/3] 改照片 ...');
    final edited = await chat.editImage(
      model: config.editModel,
      prompt: '保持照片的原样，只做这一处修改：加一副黑框眼镜。直接给出修改后的图片。',
      image: image,
    );
    File('/tmp/m12shots/live_edited.jpg').writeAsBytesSync(edited.image);
    stdout.writeln(
      '      用时 ${watch.elapsed.inSeconds}s，得到 ${edited.image.length} 字节，'
      '说明：${edited.note}\n',
    );
    chat.dispose();
    watch.reset();

    stdout.writeln('[3/3] 做首歌 ...');
    final music = MusicClient(config);
    final task = await music.run(
      prompt: '写给毕业班的歌，舍不得，但是要笑着往前走',
      style: 'pop',
      onProgress: (t) =>
          stdout.write('      进度 ${(t.progress * 100).round()}%\r'),
    );
    stdout.writeln();
    if (task.isFailed || task.songs.isEmpty) {
      stdout.writeln('      没有生成出来：${task.error}');
    } else {
      stdout.writeln(
        '      用时 ${watch.elapsed.inSeconds}s，生成 ${task.songs.length} 首：',
      );
      for (final song in task.songs) {
        stdout.writeln('      - ${song.title}（${song.durationLabel}）');
      }
    }
    music.dispose();
  }, timeout: const Timeout(Duration(minutes: 8)));
}
