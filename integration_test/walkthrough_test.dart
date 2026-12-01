// 逐页截图，并（在给了密钥时）真实调用一次三个例子。
//
// 用法：
//   flutter test integration_test/walkthrough_test.dart -d <设备> \
//     --dart-define=SHOT_DIR=/绝对路径 \
//     --dart-define=DEMO_BASE_URL=... --dart-define=DEMO_API_KEY=... \
//     --dart-define=DEMO_VISION=... --dart-define=DEMO_EDIT=... \
//     --dart-define=DEMO_IMAGE=/路径/演示图.jpg
//
// 没给密钥时只截"未配置"状态，不调用接口。
import 'dart:io';

import 'package:ai_studio/config/settings.dart';
import 'package:ai_studio/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const _shotDir = String.fromEnvironment('SHOT_DIR');
const _baseUrl = String.fromEnvironment('DEMO_BASE_URL');
const _apiKey = String.fromEnvironment('DEMO_API_KEY');
const _vision = String.fromEnvironment('DEMO_VISION');
const _edit = String.fromEnvironment('DEMO_EDIT');
const _imagePath = String.fromEnvironment('DEMO_IMAGE');

bool get _live => _apiKey.isNotEmpty;

Future<void> _shot(String name) async {
  if (_shotDir.isEmpty) return;
  await Future<void>.delayed(const Duration(milliseconds: 800));
  // iOS 模拟器与 Mac 共享文件系统，直接写文件；
  // Android 上这段代码在设备里跑，文件系统不共享，要用 flutter drive 的 --screenshot 参数落盘。
  final bytes = await IntegrationTestWidgetsFlutterBinding.instance.takeScreenshot(name);
  if (Platform.isIOS) {
    await File('$_shotDir/$name.png').writeAsBytes(bytes);
  }
}



void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('逐页截图', (tester) async {
    final image = _imagePath.isEmpty ? null : File(_imagePath).readAsBytesSync();
    final config = ModelConfig(
      baseUrl: _baseUrl,
      apiKey: _apiKey,
      visionModel: _vision,
      editModel: _edit,
    );
    await tester.pumpWidget(StudioApp(config: config, demoImage: image));
    await tester.pump(const Duration(milliseconds: 800));

    // 看照片
    await _shot(_live ? 'ios_01_vision_ready' : 'ios_01_vision_empty');

    // 设置页
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await _shot('ios_04_settings');
    await tester.pageBack();
    await tester.pumpAndSettle();

    // 做首歌
    await tester.tap(find.text('做首歌'));
    await tester.pumpAndSettle();
    await _shot(_live ? 'ios_05_music_ready' : 'ios_05_music_empty');

    // 改照片
    await tester.tap(find.text('改照片'));
    await tester.pumpAndSettle();
    await _shot(_live ? 'ios_06_edit_ready' : 'ios_06_edit_empty');

    if (!_live) return;

    // 真实调用：看照片
    await tester.tap(find.text('看照片'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('看看里面有什么'));
    await tester.pump(const Duration(seconds: 2));
    await _shot('ios_02_vision_busy');
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(seconds: 1));
      if (find.text('模型说').evaluate().isNotEmpty) break;
    }
    await _shot('ios_03_vision_result');

    // 真实调用：改照片
    await tester.tap(find.text('改照片'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('开始改'));
    await tester.enterText(find.byType(TextField).first, '加一副黑框眼镜');
    await tester.tap(find.text('开始改'));
    await tester.pump(const Duration(seconds: 2));
    await _shot('ios_07_edit_busy');
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(seconds: 1));
      if (find.text('改后').evaluate().isNotEmpty) break;
      if (find.textContaining('模型没有返回图片').evaluate().isNotEmpty) break;
    }
    await tester.pump(const Duration(milliseconds: 800));
    await _shot('ios_08_edit_result');

    // 真实调用：做首歌（不截结果，只验证流程能走通）
    await tester.tap(find.text('做首歌'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '写给毕业班的歌，舍不得，但是要笑着往前走');
    await tester.tap(find.text('开始做'));
    await tester.pump(const Duration(seconds: 2));
    await _shot('ios_09_music_busy');
    for (var i = 0; i < 180; i++) {
      await tester.pump(const Duration(seconds: 1));
      if (find.text('做好了').evaluate().isNotEmpty) break;
      if (find.textContaining('没有生成出来').evaluate().isNotEmpty) break;
    }
    await tester.pump(const Duration(milliseconds: 800));
    await _shot('ios_10_music_result');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
