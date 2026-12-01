import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/common.dart';

/// 首次启动的三步介绍。只出现一次，可以跳过。
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  int _page = 0;

  static const _steps = [
    (icon: Icons.visibility_outlined, title: '看', text: '拍一张照片，模型告诉你里面有什么。'),
    (icon: Icons.music_note_outlined, title: '唱', text: '说一段话，模型写一首歌给你。'),
    (icon: Icons.auto_fix_high_outlined, title: '改', text: '选一张图，一句话让它改成另一个样子。'),
  ];

  bool get _isLast => _page == _steps.length - 1;

  void _next() {
    if (_isLast) {
      widget.onDone();
    } else {
      setState(() => _page++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = StudioPalette.of(context);
    final step = _steps[_page];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: widget.onDone, child: const Text('跳过')),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  switchInCurve: Curves.easeOutCubic,
                  layoutBuilder: _stackLayout,
                  transitionBuilder: _slide,
                  child: _stepBody(step, p),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < _steps.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: i == _page ? 20 : 8,
                      height: 8,
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: i == _page ? p.accent : p.line,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  const Spacer(),
                  // 主题里按钮的最小宽度是无限（Size.fromHeight），在 Row 里会被撑出屏幕，这里显式限宽。
                  FilledButton(
                    onPressed: _next,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(120, 52),
                    ),
                    child: Text(_isLast ? '开始用' : '下一步'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// AnimatedSwitcher 默认用 Stack + center 对齐，在 Column 里会丢约束，这里显式填满并左上对齐。
  Widget _stackLayout(Widget? current, List<Widget> previous) {
    return Stack(
      fit: StackFit.expand,
      alignment: Alignment.topLeft,
      children: <Widget>[...previous, ?current],
    );
  }

  Widget _slide(Widget child, Animation<double> anim) {
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween(begin: const Offset(0.08, 0), end: Offset.zero).animate(anim),
        child: child,
      ),
    );
  }

  Widget _stepBody(({IconData icon, String title, String text}) step, StudioPalette p) {
    return Column(
      key: ValueKey(_page),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 96),
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            color: p.accentWash,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Icon(step.icon, size: 48, color: p.accent),
        ),
        gap24,
        Text(step.title, style: StudioText.display.copyWith(color: p.ink)),
        gap12,
        Text(step.text, style: StudioText.body.copyWith(color: p.inkSoft)),
      ],
    );
  }
}
