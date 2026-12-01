import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../api/chat_client.dart';
import '../api/http_overrides.dart';
import '../api/music_client.dart';
import '../config/settings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 例二：说段话，做一首曲子。
///
/// 演示「异步任务」：提交后拿任务号，每隔几秒查一次进度，完成后取结果。
class MusicPage extends StatefulWidget {
  const MusicPage({
    super.key,
    required this.config,
    required this.onConfigChanged,
  });

  final ModelConfig config;
  final ValueChanged<ModelConfig> onConfigChanged;

  @override
  State<MusicPage> createState() => _MusicPageState();
}

class _MusicPageState extends State<MusicPage> {
  final _prompt = TextEditingController();
  String _style = 'pop';
  bool _busy = false;
  double _progress = 0;
  String _error = '';
  List<Song> _songs = const [];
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

  static const _styles = [
    ('pop', '流行'),
    ('folk', '民谣'),
    ('rock', '摇滚'),
    ('electronic', '电子'),
    ('jazz', '爵士'),
    ('classical', '古典'),
    ('chinese traditional', '国风'),
    ('children song', '儿歌'),
  ];

  @override
  void dispose() {
    _prompt.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final text = _prompt.text.trim();
    if (text.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _progress = 0;
      _error = '';
      _songs = const [];
    });
    final client = MusicClient(_config, client: makeClient());
    try {
      final task = await client.run(
        prompt: text,
        style: _style,
        onProgress: (task) {
          if (!mounted) return;
          // 进度偶尔会回跳（提交后第一帧），界面上只让它往前走。
          setState(() => _progress = task.progress > _progress ? task.progress : _progress);
        },
      );
      if (!mounted) return;
      if (task.isFailed || task.songs.isEmpty) {
        setState(() => _error = '这次没有生成出来，换个描述再试一次');
        return;
      }
      setState(() => _songs = task.songs);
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
    final p = StudioPalette.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: '返回',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 4,
        title: Text('做首歌', style: StudioText.headline),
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
              const Lede('用一两句话描述你想要的歌：唱什么、什么心情。'
                  '提交后要等大约一分钟。'),
              gap16,
              Panel(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: TextField(
                  controller: _prompt,
                  minLines: 3,
                  maxLines: 5,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    hintText: '比如：写给毕业班的歌，舍不得，但是要笑着往前走',
                  ),
                ),
              ),
              gap12,
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (id, name) in _styles)
                    ChoiceChip(
                      label: Text(name),
                      selected: _style == id,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() => _style = id),
                      selectedColor: p.accent,
                      labelStyle: TextStyle(
                        fontSize: 13,
                        color: _style == id ? Colors.white : p.ink,
                      ),
                      side: BorderSide(color: p.line),
                      showCheckmark: false,
                    ),
                ],
              ),
              gap16,
              FilledButton.icon(
                onPressed: _busy ? null : _create,
                icon: const Icon(Icons.music_note_outlined),
                label: const Text('开始做'),
              ),
              if (_busy) ...[
                gap24,
                _progressPanel(),
              ],
              if (_error.isNotEmpty) ...[
                gap16,
                ErrorNote(_error),
              ],
              if (_songs.isNotEmpty) ...[
                gap24,
                Text(
                  '做好了',
                  key: _resultKey,
                  style: StudioText.headline,
                ),
                gap12,
                for (final song in _songs) ...[
                  _SongCard(song: song),
                  const SizedBox(height: 12),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _progressPanel() {
    final p = StudioPalette.of(context);
    final percent = (_progress * 100).round();
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  '正在作曲',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                '$percent%',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: p.accent,
                ),
              ),
            ],
          ),
          gap12,
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: _progress,
              minHeight: 10,
              backgroundColor: p.accentWash,
              color: p.accent,
            ),
          ),
          gap12,
          const Lede('已经把任务交给作曲服务了，这里每几秒问一次进度。'),
        ],
      ),
    );
  }
}

/// 一首歌：封面、标题、时长，点一下播放。
class _SongCard extends StatefulWidget {
  const _SongCard({required this.song});

  final Song song;

  @override
  State<_SongCard> createState() => _SongCardState();
}

class _SongCardState extends State<_SongCard> {
  final _player = AudioPlayer();
  bool _loading = false;
  bool _playing = false;
  String _playError = '';

  Song get _song => widget.song;

  @override
  void initState() {
    super.initState();
    _player.playerStateStream.listen((state) {
      if (!mounted) return;
      final playing = state.playing;
      final done = state.processingState == ProcessingState.completed;
      if (done) {
        _player.seek(Duration.zero);
        _player.pause();
      }
      setState(() => _playing = playing && !done);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) {
      await _player.pause();
      return;
    }
    setState(() {
      _loading = true;
      _playError = '';
    });
    try {
      if (_player.processingState == ProcessingState.idle) {
        await _player.setUrl(_song.audioUrl);
      }
      await _player.play();
    } on Exception {
      if (!mounted) return;
      setState(() => _playError = '这首暂时放不出来，音频链接可能已过期');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = StudioPalette.of(context);
    return Panel(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _cover(),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _song.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  _song.durationLabel,
                  style: TextStyle(fontSize: 13, color: p.inkSoft),
                ),
                if (_playError.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    _playError,
                    style: TextStyle(fontSize: 12, color: p.danger),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          _playButton(),
        ],
      ),
    );
  }

  Widget _playButton() {
    if (_loading) {
      return const SizedBox(
        width: 48,
        height: 48,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    return IconButton.filled(
      onPressed: _toggle,
      iconSize: 28,
      icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
    );
  }

  Widget _cover() {
    final p = StudioPalette.of(context);
    final url = _song.coverUrl;
    if (url.isEmpty) {
      return Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: p.accentWash,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          Icons.album_outlined,
          color: p.accent,
          size: 28,
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: 56,
          height: 56,
          color: p.accentWash,
          child: Icon(
            Icons.album_outlined,
            color: p.accent,
            size: 28,
          ),
        ),
      ),
    );
  }
}
