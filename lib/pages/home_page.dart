import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../config/settings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'about_page.dart';
import 'edit_page.dart';
import 'music_page.dart';
import 'vision_page.dart';

/// 首页：工作台。三张工具卡是入口，设置和关于在右上角。
class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.config,
    required this.onConfigChanged,
    required this.onThemeChanged,
    required this.themeMode,
    this.demoImage,
  });

  final ModelConfig config;
  final ValueChanged<ModelConfig> onConfigChanged;
  final ValueChanged<ThemeMode> onThemeChanged;
  final ThemeMode themeMode;
  final Uint8List? demoImage;

  @override
  Widget build(BuildContext context) {
    final p = StudioPalette.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('看唱改', style: StudioText.title),
        actions: [
          IconButton(
            tooltip: '设置',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => openSettings(context, config, onConfigChanged),
          ),
          IconButton(
            tooltip: '关于',
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AboutPage(
                  themeMode: themeMode,
                  onThemeChanged: onThemeChanged,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text('三个小工具', style: StudioText.display.copyWith(color: p.ink)),
            gap8,
            const Lede('拍张照让它看，说段话让它唱，选张图让它改。'
                '每一个都是直接在手机上调大模型，不经过自己的服务器。'),
            gap24,
            if (!config.isReady) ...[
              NeedSetup(onGo: () => openSettings(context, config, onConfigChanged)),
              gap16,
            ],
            ToolCard(
              icon: Icons.photo_camera_outlined,
              title: '看照片',
              subtitle: '拍一张，模型告诉你里面有什么',
              tint: p.accent,
              onTap: () => _open(context, VisionPage(
                config: config,
                onConfigChanged: onConfigChanged,
                initialImage: demoImage,
              )),
            ),
            gap12,
            ToolCard(
              icon: Icons.music_note_outlined,
              title: '做首歌',
              subtitle: '说一段话，模型写一首歌给你',
              tint: p.coral,
              onTap: () => _open(context, MusicPage(
                config: config,
                onConfigChanged: onConfigChanged,
              )),
            ),
            gap12,
            ToolCard(
              icon: Icons.auto_fix_high_outlined,
              title: '改照片',
              subtitle: '选一张图，一句话让它改成另一个样子',
              tint: p.sun,
              onTap: () => _open(context, EditPage(
                config: config,
                onConfigChanged: onConfigChanged,
                initialImage: demoImage,
              )),
            ),
          ],
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }
}
