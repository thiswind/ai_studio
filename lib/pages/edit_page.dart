import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../api/chat_client.dart';
import '../api/http_overrides.dart';
import '../config/settings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 例三：上传一张照片，说一句话，在上面加东西。
///
/// 请求格式和「看照片」完全一样，区别只在模型：这里的模型要能把图画出来，
/// 回答里夹带一张 base64 编码的新图。
class EditPage extends StatefulWidget {
  const EditPage({
    super.key,
    required this.config,
    required this.onConfigChanged,
    this.initialImage,
  });

  final ModelConfig config;
  final ValueChanged<ModelConfig> onConfigChanged;

  /// 可选：页面打开时就带着一张照片（测试与演示用，正常使用时为空）。
  final Uint8List? initialImage;

  @override
  State<EditPage> createState() => _EditPageState();
}

class _EditPageState extends State<EditPage> {
  final _picker = ImagePicker();
  final _instruction = TextEditingController();
  Uint8List? _source;
  Uint8List? _result;
  String _note = '';
  bool _busy = false;
  String _error = '';
  final _resultKey = GlobalKey();

  ModelConfig get _config => widget.config;

  /// 把新出现的内容滚进视口。
  void _reveal(GlobalKey key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = key.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          alignment: 0.1,
        );
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _source = widget.initialImage;
  }

  static const _samples = [
    '加一副黑框眼镜',
    '背景换成海边日落',
    '加一顶红色贝雷帽',
    '让它变成水彩画风格',
  ];

  @override
  void dispose() {
    _instruction.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 90, maxWidth: 1280);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _source = bytes;
      _result = null;
      _note = '';
      _error = '';
    });
  }

  Future<void> _edit() async {
    final bytes = _source;
    final text = _instruction.text.trim();
    if (bytes == null || text.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = '';
      _result = null;
      _note = '';
    });
    final client = ChatClient(_config, client: makeClient());
    try {
      final result = await client.editImage(
        model: _config.editModel,
        prompt: '保持照片的原样，只做这一处修改：$text。直接给出修改后的图片。',
        image: bytes,
      );
      if (!mounted) return;
      setState(() {
        _result = result.image;
        _note = result.note;
      });
      _reveal(_resultKey);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } on Exception {
      if (!mounted) return;
      setState(() => _error = '网络出错了，检查一下网络再试');
    } finally {
      client.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: '返回',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 4,
        title: Text('改照片', style: StudioText.headline),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            if (!_config.isReady)
              NeedSetup(
                onGo: () => openSettings(context, _config, widget.onConfigChanged),
              )
            else ...[
              const Lede('选一张照片，说一句话，模型在上面改。大约要等半分钟。'),
              gap16,
              if (_result == null) _sourceStage() else _resultStage(),
              if (_busy) ...[
                gap16,
                const BusyLine('模型正在改图，这一步比较慢'),
              ],
              if (_error.isNotEmpty) ...[
                gap16,
                ErrorNote(_error),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _sourceStage() {
    final p = StudioPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _frame(
          child: _source == null ? _placeholder() : Image.memory(_source!, fit: BoxFit.cover),
        ),
        gap16,
        OutlinedButton.icon(
          onPressed: _busy ? null : _pick,
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(_source == null ? '选一张照片' : '换一张'),
        ),
        gap16,
        TextField(
          controller: _instruction,
          enabled: !_busy,
          minLines: 2,
          maxLines: 4,
          style: const TextStyle(fontSize: 16, height: 1.5),
          decoration: const InputDecoration(hintText: '想怎么改？比如：加一副黑框眼镜'),
        ),
        gap12,
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final sample in _samples)
              ActionChip(
                label: Text(sample),
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _instruction.text = sample;
                        }),
                side: BorderSide(color: p.line),
                backgroundColor: p.card,
                labelStyle: TextStyle(fontSize: 13, color: p.ink),
              ),
          ],
        ),
        gap16,
        FilledButton.icon(
          onPressed: _busy || _source == null ? null : _edit,
          icon: const Icon(Icons.auto_fix_high_outlined),
          label: const Text('开始改'),
        ),
      ],
    );
  }

  Widget _resultStage() {
    final p = StudioPalette.of(context);
    return Column(
      key: _resultKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  _frame(
                    height: 190,
                    child: Image.memory(_source!, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 8),
                  Text('原图', style: TextStyle(fontSize: 13, color: p.inkSoft)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [
                  _frame(
                    height: 190,
                    child: Image.memory(_result!, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '改后',
                    style: TextStyle(
                      fontSize: 13,
                      color: p.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_note.isNotEmpty) ...[
          gap16,
          Panel(
            padding: const EdgeInsets.all(14),
            child: Text(
              _note,
              style: TextStyle(fontSize: 14, height: 1.5, color: p.inkSoft),
            ),
          ),
        ],
        gap16,
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _busy ? null : _pick,
                child: const Text('换一张'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _result = null;
                          _note = '';
                        }),
                child: const Text('再改一处'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _frame({required Widget child, double height = 300}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(height: height, width: double.infinity, child: child),
    );
  }

  Widget _placeholder() {
    final p = StudioPalette.of(context);
    return Container(
      height: 300,
      color: p.accentWash,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_photo_alternate_outlined, size: 44, color: p.accent),
          const SizedBox(height: 12),
          Text('还没有照片', style: TextStyle(fontSize: 15, color: p.inkSoft)),
        ],
      ),
    );
  }
}
