// App Store 截图专用：1206×2622 槽位用，在 iPhone 18 Pro 模拟器上原生拍摄。
//
// 用法（在 ai_studio/ 目录下）：
//   flutter test integration_test/appstore_shots_test.dart -d <模拟器 UDID> \
//     --dart-define=SHOT_DIR=$PWD/screenshots/appstore
//
// 与 screenshot_test.dart 同一套 MockClient 假数据，差别只在取景：
//   - 首页：密钥栏显示"已就绪"（审核员拿到 key 后看到的就是这个样子）
//   - 看照片：结果页
//   - 做首歌：结果页
//   - 改照片：结果页（带改后的图）
//   - 关于页：含隐私说明
// 每个场景一个独立的 testWidgets（runApp 在同一棵树上重复调用不会替换 App）。
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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
late Uint8List _demoJpg;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> shot(String name) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final bytes = await binding.takeScreenshot(name);
    await File('$_shotDir/$name.png').writeAsBytes(bytes);
    // ignore: avoid_print
    print('shot $name');
  }

  Future<void> boot(WidgetTester tester, {bool withImage = false}) async {
    runAppForTest(
      config: const ModelConfig(apiKey: 'sk-demo-not-a-real-key'),
      demoImage: withImage ? _demoJpg : null,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
  }

  setUpAll(() async {
    _demoJpg = (await rootBundle.load('assets/demo/classroom.jpg')).buffer.asUint8List();
    // "改照片"的结果图：黑板换成星空，审核员一眼能看出改了什么。
    final editedJpg = (await rootBundle.load('assets/demo/classroom_starry.jpg')).buffer.asUint8List();
    final editedB64 = base64Encode(editedJpg);
    overrideClient = MockClient((req) async {
      final url = req.url.toString();
      Map<String, dynamic> body = {};
      if (url.contains('/chat/completions')) {
        final reqBody = jsonDecode(req.body) as Map<String, dynamic>;
        final isEdit = reqBody['model'].toString().contains('image');
        final content = isEdit
            ? '把黑板换成了星空，讲台和课桌都留着。\n\n![image](data:image/jpeg;base64,$editedB64)'
            : '这是一张教室里的照片。\n\n- 一块黑板，上面写着几行字\n'
                '- 几张课桌，桌上放着笔记本电脑\n- 窗外是树，光线很亮';
        body = {
          'choices': [
            {
              'message': {'content': content},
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

  testWidgets('appstore_01_home', (tester) async {
    await boot(tester);
    await shot('appstore_01_home');
  });

  testWidgets('appstore_02_vision', (tester) async {
    await boot(tester, withImage: true);
    await tester.tap(find.text('看照片'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('看看里面有什么'));
    await tester.tap(find.text('看看里面有什么'));
    for (var i = 0; i < 20 && find.textContaining('黑板').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));
    await shot('appstore_02_vision');
  });

  testWidgets('appstore_03_music', (tester) async {
    await boot(tester);
    await tester.tap(find.text('做首歌'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '写给毕业班的歌，舍不得，但是要笑着往前走');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('开始做'));
    await tester.tap(find.text('开始做'));
    for (var i = 0; i < 12 && find.text('放学路上的风').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));
    await shot('appstore_03_music');
  });

  testWidgets('appstore_04_edit', (tester) async {
    await boot(tester, withImage: true);
    await tester.tap(find.text('改照片'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '把黑板换成星空');
    // 先收键盘，否则"开始改"按钮可能被挡住/滚出可视区
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('开始改'));
    await tester.tap(find.text('开始改'));
    for (var i = 0; i < 20 && find.text('改后').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));
    await shot('appstore_04_edit');
  });

  testWidgets('appstore_05_about', (tester) async {
    await boot(tester);
    await tester.tap(find.byTooltip('关于'));
    await tester.pumpAndSettle();
    await shot('appstore_05_about');
  });
}
