import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/settings.dart';
import 'pages/about_page.dart';
import 'pages/edit_page.dart';
import 'pages/home_page.dart';
import 'pages/music_page.dart';
import 'pages/onboarding_page.dart';
import 'pages/settings_page.dart';
import 'pages/vision_page.dart';
import 'theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var config = await ModelConfig.load();
  // 构建期注入（只给演示机用）：--dart-define-from-file=demo_config.json
  // 四个 DEMO_* 变量任意一个非空，就用它们覆盖本机保存的配置。
  const demoBaseUrl = String.fromEnvironment('DEMO_BASE_URL');
  if (demoBaseUrl.isNotEmpty) {
    config = ModelConfig(
      baseUrl: demoBaseUrl,
      apiKey: const String.fromEnvironment('DEMO_API_KEY'),
      visionModel: const String.fromEnvironment('DEMO_VISION'),
      editModel: const String.fromEnvironment('DEMO_EDIT'),
    );
  }
  final demoImagePath = const String.fromEnvironment('DEMO_IMAGE');
  Uint8List? demoImage;
  if (demoImagePath.isNotEmpty) {
    final file = File(demoImagePath);
    if (await file.exists()) demoImage = await file.readAsBytes();
  }
  final prefs = await SharedPreferences.getInstance();
  final onboarded = prefs.getBool('onboarded') ?? false;
  // 截图模式：--dart-define=DEMO_TOUR=1 时跳过引导页。
  const tour = bool.fromEnvironment('DEMO_TOUR');
  runApp(
    StudioApp(
      config: config,
      demoImage: demoImage,
      showOnboarding: !onboarded && !tour,
    ),
  );
}

/// 测试入口：跳过 main() 里的异步加载，直接用给定配置把 App 拉起来。
void runAppForTest({
  ModelConfig? config,
  Uint8List? demoImage,
  bool showOnboarding = false,
}) {
  runApp(
    StudioApp(
      config: config ?? const ModelConfig(),
      demoImage: demoImage,
      showOnboarding: showOnboarding,
    ),
  );
}

/// 「看唱改」：首页是工作台，三个工具各自一个页面。
class StudioApp extends StatefulWidget {
  const StudioApp({
    super.key,
    required this.config,
    this.demoImage,
    this.showOnboarding = false,
  });

  final ModelConfig config;

  /// 可选：打开时就带着一张演示照片（测试与演示用，正常使用时为空）。
  final Uint8List? demoImage;

  final bool showOnboarding;

  @override
  State<StudioApp> createState() => _StudioAppState();
}

class _StudioAppState extends State<StudioApp> {
  late ModelConfig _config = widget.config;
  ThemeMode _mode = ThemeMode.system;
  // 引导页只在首次启动出现；关掉后直接换 home，不走 Navigator（这里的 context 在 MaterialApp 之上）。
  bool _showOnboarding = false;

  @override
  void initState() {
    super.initState();
    _showOnboarding = widget.showOnboarding;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '看唱改',
      debugShowCheckedModeBanner: false,
      theme: buildStudioTheme(Brightness.light),
      darkTheme: buildStudioTheme(Brightness.dark),
      themeMode: _mode,
      home: _showOnboarding
          ? OnboardingPage(onDone: _finishOnboarding)
          : _home(),
    );
  }

  Future<void> _finishOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarded', true);
    if (!mounted) return;
    setState(() => _showOnboarding = false);
  }

  Widget _home() {
    // 截图用：--dart-define=DEMO_PAGE=vision|music|edit|settings|about，启动后直接进那一页。
    const page = String.fromEnvironment('DEMO_PAGE');
    if (page.isNotEmpty) {
      final target = switch (page) {
        'vision' => VisionPage(config: _config, onConfigChanged: _applyConfig, initialImage: widget.demoImage),
        'music' => MusicPage(config: _config, onConfigChanged: _applyConfig),
        'edit' => EditPage(config: _config, onConfigChanged: _applyConfig, initialImage: widget.demoImage),
        'settings' => SettingsPage(config: _config, onSaved: _applyConfig),
        'about' => AboutPage(themeMode: _mode, onThemeChanged: (m) => setState(() => _mode = m)),
        _ => null,
      };
      if (target != null) {
        return Navigator(
          onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => target),
        );
      }
    }
    return HomePage(
      config: _config,
      demoImage: widget.demoImage,
      onConfigChanged: _applyConfig,
      onThemeChanged: (m) => setState(() => _mode = m),
      themeMode: _mode,
    );
  }

  void _applyConfig(ModelConfig c) => setState(() => _config = c);
}
