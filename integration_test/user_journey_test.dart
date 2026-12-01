// 用户旅程级集成测试：不打真实网络，接口请求全部走 MockClient。
//
// 用法：flutter test integration_test/user_journey_test.dart -d <设备>
//
// 覆盖：首次启动引导 → 首页 → 三个工具页 → 设置 → 关于，
// 以及看照片、做首歌两条真实调用链（mock 接口）、无密钥引导。
// 不测：真拍照/相册（image_picker 没法在测试里弹系统相册，用 demoImage 带图启动）、
//       音频播放（just_audio 不点播放按钮）。

import 'dart:convert';
import 'dart:typed_data';

import 'package:ai_studio/api/http_overrides.dart';
import 'package:ai_studio/config/settings.dart';
import 'package:ai_studio/main.dart';
import 'package:ai_studio/pages/about_page.dart';
import 'package:ai_studio/pages/edit_page.dart';
import 'package:ai_studio/pages/music_page.dart';
import 'package:ai_studio/pages/onboarding_page.dart';
import 'package:ai_studio/pages/settings_page.dart';
import 'package:ai_studio/pages/vision_page.dart';
import 'package:ai_studio/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 1x1 红色 PNG：让「看照片」「改照片」页一打开就带着一张图。
final Uint8List kDemoPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFBQIAX8jx0gAAAABJRU5ErkJggg==',
);

const _fakeKey = 'sk-test-fake-key';
const _visionAnswer = '这是一张测试图';

/// 模拟接口返回。body 必须用 utf-8 字节 + 显式 charset，`http.Response(text)` 默认按 latin1 编码，中文会炸。
http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

/// 作曲任务的前两次查询返回「进行中」，第三次才返回「完成」，
/// 这样页面上的进度条和轮询逻辑才真的被走到（mock 立刻成功会跳过中间态）。
int _pollCount = 0;

http.Client _mockClient() => MockClient((request) async {
  if (request.url.path.endsWith('/chat/completions')) {
    return _json({
      'choices': [
        {
          'message': {'content': _visionAnswer},
        },
      ],
    });
  }
  if (request.url.path.endsWith('/suno/submit/music')) {
    return _json({'code': 'success', 'data': 'task123'});
  }
  if (request.url.path.endsWith('/suno/fetch/task123')) {
    _pollCount++;
    if (_pollCount <= 2) {
      return _json({
        'code': 'success',
        'data': {'status': 'RUNNING', 'progress': _pollCount == 1 ? '10%' : '60%', 'data': []},
      });
    }
    return _json({
      'code': 'success',
      'data': {
        'status': 'SUCCESS',
        'progress': '100%',
        'data': [
          {
            'title': '测试歌',
            'duration': 95.0,
            'cld2AudioUrl': 'https://example.com/a.mp3',
            'cld2ImageUrl': 'https://example.com/c.jpg',
          },
        ],
      },
    });
  }
  return _json({}, 404);
});

/// 页面级的竖向滚动列表。TextField 内部也是 Scrollable（横向），要排除掉，
/// 否则 scrollUntilVisible 会在输入框里滚文字。
final _pageScrollable = find.byWidgetPredicate(
  (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
);

Future<void> _boot(WidgetTester tester, {ModelConfig? config, bool onboarding = false}) async {
  runAppForTest(
    config: config ?? const ModelConfig(apiKey: _fakeKey),
    demoImage: kDemoPng,
    showOnboarding: onboarding,
  );
  await tester.pump();
}

/// 等到 [finder] 出现，最多等 [rounds] 轮、每轮 5 秒虚拟时间。
Future<void> _pumpUntil(WidgetTester tester, Finder finder, {int rounds = 6}) async {
  for (var i = 0; i < rounds && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(seconds: 5));
  }
  expect(finder, findsWidgets);
}

/// 断言控件完整落在屏幕内。
void _expectOnScreen(WidgetTester tester, Finder finder) {
  final rect = tester.getRect(finder);
  final screen = Offset(
    tester.view.physicalSize.width / tester.view.devicePixelRatio,
    tester.view.physicalSize.height / tester.view.devicePixelRatio,
  );
  expect(rect.left, greaterThanOrEqualTo(0));
  expect(rect.top, greaterThanOrEqualTo(0));
  expect(rect.right, lessThanOrEqualTo(screen.dx));
  expect(rect.bottom, lessThanOrEqualTo(screen.dy));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _pollCount = 0;
    overrideClient = _mockClient();
  });

  tearDown(() {
    overrideClient = null;
  });

  testWidgets('1 首次启动：走完三步引导后进首页', (tester) async {
    await _boot(tester, onboarding: true);
    expect(find.text('看'), findsOneWidget);
    await tester.tap(find.text('下一步'));
    await tester.pumpAndSettle();
    expect(find.text('唱'), findsOneWidget);
    await tester.tap(find.text('下一步'));
    await tester.pumpAndSettle();
    expect(find.text('改'), findsOneWidget);
    await tester.tap(find.text('开始用'));
    await tester.pumpAndSettle();
    expect(find.text('三个小工具'), findsOneWidget);
    expect(find.byType(OnboardingPage), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('onboarded'), isTrue);
  });

  testWidgets('2 引导页「跳过」直接进首页', (tester) async {
    await _boot(tester, onboarding: true);
    await tester.tap(find.text('跳过'));
    await tester.pumpAndSettle();
    expect(find.text('三个小工具'), findsOneWidget);
    expect(find.byType(OnboardingPage), findsNothing);
  });

  testWidgets('3 引导页「下一步」按钮完整显示在屏幕内', (tester) async {
    await _boot(tester, onboarding: true);
    _expectOnScreen(tester, find.widgetWithText(FilledButton, '下一步'));
  });

  testWidgets('4 首页进三个工具页并返回', (tester) async {
    await _boot(tester);
    expect(find.text('三个小工具'), findsOneWidget);
    for (final (card, page) in const [
      ('看照片', VisionPage),
      ('做首歌', MusicPage),
      ('改照片', EditPage),
    ]) {
      await tester.tap(find.widgetWithText(ToolCard, card));
      await tester.pumpAndSettle();
      expect(find.byType(page), findsOneWidget);
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      expect(find.text('三个小工具'), findsOneWidget);
    }
  });

  testWidgets('5 设置页：地址预填、密钥为空、能保存', (tester) async {
    // 出厂状态：地址预填、密钥为空
    await _boot(tester, config: const ModelConfig());
    await tester.tap(find.byTooltip('设置'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.textContaining('apinexus.pro'), findsOneWidget);
    // 输入框里预填的值通过 controller 读出来验证。
    final base = tester.widget<TextField>(find.byType(TextField).at(0));
    expect(base.controller!.text, ModelConfig.kDefaultBaseUrl);
    final key = tester.widget<TextField>(find.byType(TextField).at(1));
    expect(key.controller!.text, '');
    // 填上密钥再保存，首页的「还差一步」应该消失
    await tester.enterText(find.byType(TextField).at(1), _fakeKey);
    // 软键盘弹出后「保存」被顶出视口，ListView 懒构建，先把页面滚到底再点
    // （不用 scrollUntilVisible：拖拽松手后的惯性滚动会让位置回弹）
    await tester.pumpAndSettle();
    final controller = tester.state<ScrollableState>(_pageScrollable).position;
    controller.jumpTo(controller.maxScrollExtent);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '保存'));
    await tester.pumpAndSettle();
    expect(find.text('已保存'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('还差一步'), findsNothing);
    final saved = await ModelConfig.load();
    expect(saved.apiKey, _fakeKey);
  });

  testWidgets('6 关于页：有版本号与源代码', (tester) async {
    await _boot(tester);
    await tester.tap(find.byTooltip('关于'));
    await tester.pumpAndSettle();
    expect(find.byType(AboutPage), findsOneWidget);
    expect(find.textContaining('版本'), findsWidgets);
    expect(find.text('源代码'), findsOneWidget);
  });

  testWidgets('7 看照片：带图启动，mock 回答后出现结果', (tester) async {
    await _boot(tester);
    await tester.tap(find.widgetWithText(ToolCard, '看照片'));
    await tester.pumpAndSettle();
    expect(find.text('看看里面有什么'), findsOneWidget);
    await tester.tap(find.text('看看里面有什么'));
    await tester.pump();
    for (var i = 0; i < 10 && find.byType(MarkdownBody).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.byType(MarkdownBody), findsOneWidget);
    expect(find.textContaining(_visionAnswer), findsOneWidget);
    expect(find.text('模型说'), findsOneWidget);
  });

  testWidgets('8 做首歌：提交后轮询直到歌出来', (tester) async {
    await _boot(tester);
    await tester.tap(find.widgetWithText(ToolCard, '做首歌'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '写给课堂的测试歌');
    await tester.tap(find.widgetWithText(FilledButton, '开始做'));
    await tester.pump();
    // 提交后立刻进轮询，第一次查到 RUNNING，进度面板出现
    await _pumpUntil(tester, find.byType(LinearProgressIndicator), rounds: 4);
    expect(find.text('正在作曲'), findsOneWidget);
    expect(find.text('10%'), findsOneWidget);
    expect(find.text('测试歌'), findsNothing);
    // 轮询间隔 4 秒，用 pump(Duration) 推虚拟时钟；第二次查到 60%
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('60%'), findsOneWidget);
    // 第三次查到 SUCCESS，歌出来、进度条消失
    await _pumpUntil(tester, find.text('测试歌'), rounds: 4);
    expect(find.text('做好了'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('1:35'), findsOneWidget);
    expect(_pollCount, 3);
  });

  testWidgets('9 没填密钥：首页提示「还差一步」，「去设置」进设置页', (tester) async {
    await _boot(tester, config: const ModelConfig());
    expect(find.text('还差一步'), findsOneWidget);
    await tester.tap(find.text('去设置'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
  });
}
