import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:image_picker/image_picker.dart';

import '../api/chat_client.dart';
import '../api/http_overrides.dart';
import '../config/settings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 例一：拍张照，看看里面有什么。
///
/// 演示「多模态一问一答」：照片转成 base64 放进请求体，一次请求拿到回答。
class VisionPage extends StatefulWidget {
  const VisionPage({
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
  State<VisionPage> createState() => _VisionPageState();
}

class _VisionPageState extends State<VisionPage> {
  final _picker = ImagePicker();
  Uint8List? _bytes;
  bool _busy = false;
  String _answer = '';
  String _error = '';
  final _resultKey = GlobalKey();

  ModelConfig get _config => widget.config;

  @override
  void initState() {
    super.initState();
    _bytes = widget.initialImage;
  }

  Future<void> _pick(ImageSource source) async {
    final file = await _picker.pickImage(source: source, imageQuality: 80, maxWidth: 1280);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _bytes = bytes;
      _answer = '';
      _error = '';
    });
  }

  Future<void> _ask() async {
    final bytes = _bytes;
    if (bytes == null) return;
    setState(() {
      _busy = true;
      _error = '';
      _answer = '';
    });
    final client = ChatClient(_config, client: makeClient());
    try {
      final answer = await client.chat(
        model: _config.visionModel,
        prompt: '看看这张照片里有什么。用中文，先一句话说整体，再分三四条说细节。',
        image: bytes,
      );
      if (!mounted) return;
      setState(() => _answer = answer);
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

  /// 把新出现的内容滚进视口，否则结果在屏幕外，用户不知道已经出来了。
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
  Widget build(BuildContext context) {
    final p = StudioPalette.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: '返回',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 4,
        title: Text('看照片', style: StudioText.headline),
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
              const Lede('拍一张，或者从相册选一张。模型会告诉你里面有什么。'),
              gap16,
              _photoBox(),
              gap16,
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : () => _pick(ImageSource.camera),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('拍照'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('相册'),
                    ),
                  ),
                ],
              ),
              gap12,
              FilledButton.icon(
                onPressed: _busy || _bytes == null ? null : _ask,
                icon: const Icon(Icons.auto_awesome_outlined),
                label: const Text('看看里面有什么'),
              ),
              if (_busy) ...[
                gap16,
                const BusyLine('模型正在看照片'),
              ],
              if (_error.isNotEmpty) ...[
                gap16,
                ErrorNote(_error),
              ],
              if (_answer.isNotEmpty) ...[
                gap24,
                Text(
                  '模型说',
                  key: _resultKey,
                  style: StudioText.headline,
                ),
                gap12,
                Panel(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: MarkdownBody(
                    data: _answer,
                    selectable: true,
                    styleSheet: MarkdownStyleSheet(
                      p: TextStyle(fontSize: 16, height: 1.6, color: p.ink),
                      pPadding: const EdgeInsets.symmetric(vertical: 6),
                      listBullet: TextStyle(fontSize: 16, height: 1.6, color: p.ink),
                      h1: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.ink),
                      h2: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: p.ink),
                      strong: TextStyle(fontWeight: FontWeight.w600, color: p.ink),
                      blockquote: TextStyle(color: p.inkSoft),
                      blockquoteDecoration: BoxDecoration(
                        color: p.accentWash,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      blockquotePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _photoBox() {
    final bytes = _bytes;
    if (bytes == null) {
      return _photoPlaceholder();
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Image.memory(bytes, fit: BoxFit.cover),
    );
  }

  Widget _photoPlaceholder() {
    final p = StudioPalette.of(context);
    return Container(
      height: 260,
      decoration: BoxDecoration(
        color: p.accentWash,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.line),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_a_photo_outlined, size: 44, color: p.accent),
          const SizedBox(height: 12),
          Text(
            '还没有照片',
            style: TextStyle(fontSize: 15, color: p.inkSoft),
          ),
        ],
      ),
    );
  }
}
