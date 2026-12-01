import 'package:flutter/material.dart';

import '../config/settings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 设置页：接口地址、密钥、两个模型 ID。地址和模型出厂已预填，密钥为空。
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.config, required this.onSaved});

  final ModelConfig config;
  final ValueChanged<ModelConfig> onSaved;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _baseUrl;
  late final TextEditingController _apiKey;
  late final TextEditingController _vision;
  late final TextEditingController _edit;
  bool _showKey = false;

  @override
  void initState() {
    super.initState();
    _baseUrl = TextEditingController(text: widget.config.baseUrl);
    _apiKey = TextEditingController(text: widget.config.apiKey);
    _vision = TextEditingController(text: widget.config.visionModel);
    _edit = TextEditingController(text: widget.config.editModel);
  }

  @override
  void dispose() {
    _baseUrl.dispose();
    _apiKey.dispose();
    _vision.dispose();
    _edit.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final next = ModelConfig(
      baseUrl: _baseUrl.text.trim(),
      apiKey: _apiKey.text.trim(),
      visionModel: _vision.text.trim(),
      editModel: _edit.text.trim(),
    );
    await next.save();
    if (!mounted) return;
    widget.onSaved(next);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已保存')));
  }

  @override
  Widget build(BuildContext context) {
    final p = StudioPalette.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('设置', style: StudioText.headline)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            const SectionLabel('接口'),
            gap8,
            const Lede('地址和模型已经填好，只需要填上你自己的 API Key。'
                '密钥只保存在这台手机上，不会上传到任何地方。'),
            gap16,
            Panel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _field(
                    controller: _baseUrl,
                    label: 'Base URL',
                    hint: 'https://example.com/v1',
                    helper: '接口基础地址：去哪里调用模型',
                    onReset: () => _baseUrl.text = ModelConfig.kDefaultBaseUrl,
                  ),
                  Divider(height: 1, indent: 20, endIndent: 20, color: p.line),
                  _field(
                    controller: _apiKey,
                    label: 'API Key',
                    hint: '填你的 API Key',
                    helper: '身份凭证：调用模型时要带上的那串字符',
                    obscure: !_showKey,
                    trailing: IconButton(
                      tooltip: _showKey ? '隐藏密钥' : '显示密钥',
                      icon: Icon(
                        _showKey ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      ),
                      onPressed: () => setState(() => _showKey = !_showKey),
                    ),
                  ),
                ],
              ),
            ),
            gap24,
            const SectionLabel('模型'),
            gap8,
            const Lede('模型 ID 决定用哪个模型，两个功能各填一个。'),
            gap16,
            Panel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _field(
                    controller: _vision,
                    label: '看照片用的模型 ID',
                    hint: '必须支持图片输入',
                    helper: '要支持图片输入的多模态模型',
                    keyboard: false,
                    onReset: () => _vision.text = ModelConfig.kDefaultVisionModel,
                  ),
                  Divider(height: 1, indent: 20, endIndent: 20, color: p.line),
                  _field(
                    controller: _edit,
                    label: '改照片用的模型 ID',
                    hint: '必须支持图像输出',
                    helper: '要支持图像输出的模型',
                    keyboard: false,
                    onReset: () => _edit.text = ModelConfig.kDefaultEditModel,
                  ),
                ],
              ),
            ),
            gap24,
            FilledButton(onPressed: _save, child: const Text('保存')),
            gap16,
            Text(
              '把 App 发给别人时，密钥这一栏是空的，对方填自己的即可。',
              style: TextStyle(fontSize: 13, height: 1.5, color: p.inkSoft),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required String helper,
    bool obscure = false,
    bool keyboard = true,
    Widget? trailing,
    VoidCallback? onReset,
  }) {
    final p = StudioPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: p.inkSoft)),
          gap8,
          TextField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboard ? TextInputType.url : null,
            autocorrect: !keyboard,
            style: TextStyle(fontSize: 16, color: p.ink),
            decoration: InputDecoration(
              hintText: hint,
              helperText: helper,
              helperStyle: TextStyle(fontSize: 12, color: p.inkSoft),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onReset != null)
                    IconButton(
                      tooltip: '恢复默认',
                      icon: const Icon(Icons.restore_rounded, size: 20),
                      onPressed: onReset,
                    ),
                  ?trailing,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
