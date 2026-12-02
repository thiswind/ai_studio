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
          const SectionLabel('隐私'),
          gap8,
          Panel(
            padding: const EdgeInsets.all(16),
            child: Text(
              '· 不需要注册账号，App 里没有广告、统计或第三方追踪 SDK。\n'
              '· 你填的 API Key、接口地址只保存在这台手机的本地存储里，不会发给我们，也不会离开手机——它只在你点按钮时直接发给你自己选的接口服务商。\n'
              '· 照片只在处理时发送给你选的接口服务商，App 不保留副本。\n'
              '· 相机与相册权限只用于拍照片和选照片。\n'
              '· 完整隐私政策见仓库 README 的「隐私政策」链接。\n'
              '· 联系我们：thiswind@vip.qq.com',
              style: TextStyle(fontSize: 13, height: 1.6, color: p.inkSoft),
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
