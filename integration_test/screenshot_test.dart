// README 截图专用：在 iOS 模拟器里逐页渲染并落盘到 screenshots/。
//
// 用法（在 ai_studio/ 目录下）：
//   flutter test integration_test/screenshot_test.dart -d <模拟器 UDID> \
//     --dart-define=SHOT_DIR=$PWD/screenshots
//
// 不带真实密钥：接口全部走 MockClient，结果页里显示的是固定假数据。
// 每个场景一个独立的 testWidgets（runApp 在同一棵树上重复调用不会替换 App）。
import 'dart:convert';
import "dart:io";
import "dart:typed_data";

import 'package:ai_studio/api/http_overrides.dart';
import 'package:ai_studio/config/settings.dart';
import 'package:ai_studio/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';

const _shotDir = String.fromEnvironment('SHOT_DIR');

/// 演示照片：assets/demo/classroom.jpg，和 mock 回答的内容对得上。
late Uint8List _demoJpg;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> shot(String name) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final bytes = await binding.takeScreenshot(name);
    final file = File('$_shotDir/$name.png');
    await file.writeAsBytes(bytes);
    // ignore: avoid_print
    print('shot $name');
  }

  Future<void> boot(WidgetTester tester, {ModelConfig? config, bool onboarding = false, bool withImage = false}) async {
    runAppForTest(
      config: config ?? const ModelConfig(apiKey: 'demo'),
      demoImage: withImage ? _demoJpg : null,
      showOnboarding: onboarding,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
  }

  setUpAll(() async {
    _demoJpg = (await rootBundle.load('assets/demo/classroom.jpg')).buffer.asUint8List();
    overrideClient = MockClient((req) async {
      final url = req.url.toString();
      Map<String, dynamic> body = {};
      if (url.contains('/chat/completions')) {
        body = {
          'choices': [
            {
              'message': {
                'content':
                    '这是一张教室里的照片。\n\n- 一块黑板，上面写着几行字\n'
                    '- 几张课桌，桌上放着笔记本电脑\n- 窗外是树，光线很亮',
              },
            },
          ],
        };
      } else if (url.contains('/suno/submit/music')) {
        body = {'code': 'success', 'data': 'task_demo'};
      } else if (url.contains('/suno/fetch/')) {
        body = {
          'code': 'success',
          'data': {
            'status': 'SUCCESS',
            'progress': '100%',
            'data': [
              {
                'title': '放学路上的风',
                'duration': 96.0,
                'cld2AudioUrl': 'https://example.com/demo.mp3',
                'cld2ImageUrl': '',
              },
            ],
          },
        };
      }
      return http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
  });

  testWidgets('引导页', (tester) async {
    await boot(tester, onboarding: true);
    await shot('ios_01_onboarding');
  });

  testWidgets('首页', (tester) async {
    await boot(tester);
    await shot('ios_02_home');
  });

  testWidgets('看照片：出结果', (tester) async {
    await boot(tester, withImage: true);
    await tester.tap(find.text('看照片'));
    await tester.pumpAndSettle();
    await shot('ios_03_vision');
    await tester.tap(find.text('看看里面有什么'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));
    await shot('ios_04_vision_result');
  });

  testWidgets('做首歌：出结果', (tester) async {
    await boot(tester);
    await tester.tap(find.text('做首歌'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '写给毕业班的歌，舍不得，但是要笑着往前走');
    await tester.pump();
    await tester.tap(find.text('开始做'));
    // 轮询是真实计时器 + Future.delayed，FakeAsync 下要多 pump 几轮让每一步微任务都跑完。
    for (var i = 0; i < 12 && find.text('放学路上的风').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));
    await shot('ios_05_music_result');
  });

  testWidgets('改照片', (tester) async {
    await boot(tester, withImage: true);
    await tester.tap(find.text('改照片'));
    await tester.pumpAndSettle();
    await shot('ios_06_edit');
  });

  testWidgets('设置', (tester) async {
    await boot(tester);
    await tester.tap(find.byTooltip('设置'));
    await tester.pumpAndSettle();
    await shot('ios_07_settings');
  });

  testWidgets('关于', (tester) async {
    await boot(tester);
    await tester.tap(find.byTooltip('关于'));
    await tester.pumpAndSettle();
    await shot('ios_08_about');
  });
}
