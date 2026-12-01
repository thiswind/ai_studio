import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme.dart';
import '../widgets/common.dart';

const kRepoUrl = 'https://github.com/thiswind/ai_studio';

/// 关于页：版本、外观、开源地址、许可。
class AboutPage extends StatefulWidget {
  const AboutPage({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _version = '${info.version} (${info.buildNumber})');
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = StudioPalette.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('关于', style: StudioText.headline)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Center(
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Image.asset('assets/icon/app_icon.png', width: 88, height: 88),
                ),
                gap12,
                Text('看唱改', style: StudioText.title.copyWith(color: p.ink)),
                gap4,
                Text(_version.isEmpty ? '版本读取中' : '版本 $_version',
                    style: TextStyle(fontSize: 14, color: p.inkSoft)),
              ],
            ),
          ),
          gap32,
          const SectionLabel('外观'),
          gap8,
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (mode, label, icon) in const [
                  (ThemeMode.system, '跟随系统', Icons.brightness_auto_outlined),
                  (ThemeMode.light, '浅色', Icons.light_mode_outlined),
                  (ThemeMode.dark, '深色', Icons.dark_mode_outlined),
                ])
                  ListTile(
                    leading: Icon(icon, color: p.accent),
                    title: Text(label),
                    trailing: widget.themeMode == mode
                        ? Icon(Icons.check_rounded, color: p.accent)
                        : null,
                    onTap: () => widget.onThemeChanged(mode),
                  ),
              ],
            ),
          ),
          gap24,
          const SectionLabel('项目'),
          gap8,
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.code_rounded),
                  title: const Text('源代码'),
                  subtitle: const Text(kRepoUrl),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => launchUrl(Uri.parse(kRepoUrl)),
                ),
                Divider(height: 1, indent: 16, endIndent: 16, color: p.line),
                const ListTile(
                  leading: Icon(Icons.description_outlined),
                  title: Text('开源许可'),
                  subtitle: Text('MIT License'),
                ),
              ],
            ),
          ),
          gap24,
          Text(
            '这是一个教学示例：演示怎样在 Flutter 里直接调用大模型接口，'
            '不经过自己的服务器。密钥只存在你自己的手机上。',
            style: TextStyle(fontSize: 13, height: 1.5, color: p.inkSoft),
          ),
        ],
      ),
    );
  }
}
