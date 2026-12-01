import 'package:flutter/material.dart';

import '../config/settings.dart';
import '../pages/settings_page.dart';
import '../theme.dart';

/// 打开设置页；保存后把新配置回传给调用方。
Future<void> openSettings(
  BuildContext context,
  ModelConfig config,
  ValueChanged<ModelConfig> onSaved,
) {
  return Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => SettingsPage(config: config, onSaved: onSaved),
    ),
  );
}

/// 页面通用的一小块留白。
const gap4 = SizedBox(height: 4);
const gap8 = SizedBox(height: 8);
const gap12 = SizedBox(height: 12);
const gap16 = SizedBox(height: 16);
const gap24 = SizedBox(height: 24);
const gap32 = SizedBox(height: 32);

/// 圆角白卡，页面里所有内容块都用它。
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = StudioPalette.of(context);
    // 里面垫一层 Material，否则 ListTile 的水波纹会被卡片背景遮住。
    return Container(
      decoration: BoxDecoration(
        color: color ?? p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// 页面标题下面的一句说明。
class Lede extends StatelessWidget {
  const Lede(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = StudioPalette.of(context);
    return Text(
      text,
      style: TextStyle(fontSize: 15, height: 1.5, color: p.inkSoft),
    );
  }
}

/// 小节标题。
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = StudioPalette.of(context);
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: p.inkSoft,
      ),
    );
  }
}

/// 一条错误提示，可带重试。
class ErrorNote extends StatelessWidget {
  const ErrorNote(this.text, {super.key, this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final p = StudioPalette.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: p.dangerWash,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 14, height: 1.45, color: p.danger),
            ),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('重试')),
        ],
      ),
    );
  }
}

/// 没有配置密钥时，页面上显示的引导。
class NeedSetup extends StatelessWidget {
  const NeedSetup({super.key, required this.onGo});

  final VoidCallback onGo;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('还差一步', style: StudioText.headline),
          gap8,
          const Lede('到设置页填上你的 API Key，三个工具就都能用了。'
              '密钥只存在这台手机上，不会上传到任何地方。'),
          gap16,
          FilledButton(onPressed: onGo, child: const Text('去设置')),
        ],
      ),
    );
  }
}

/// 请求进行中显示的一行提示。
class BusyLine extends StatelessWidget {
  const BusyLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = StudioPalette.of(context);
    return Row(
      children: [
        SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2, color: p.accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: TextStyle(fontSize: 14, color: p.inkSoft)),
        ),
      ],
    );
  }
}

/// 工作台首页的一张工具卡：图标 + 名字 + 一句话。
class ToolCard extends StatelessWidget {
  const ToolCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tint,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = StudioPalette.of(context);
    return Material(
      color: p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 28, color: tint),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: StudioText.headline.copyWith(color: p.ink)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: TextStyle(fontSize: 14, height: 1.4, color: p.inkSoft)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.inkSoft),
            ],
          ),
        ),
      ),
    );
  }
}
