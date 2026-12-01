import 'package:ai_studio/api/music_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('作曲任务解析', () {
    test('进行中的任务', () {
      final task = SongTask.fromJson({'status': 'RUNNING', 'progress': '35%'});
      expect(task.phase, SongPhase.running);
      expect(task.progress, closeTo(0.35, 1e-6));
      expect(task.songs, isEmpty);
    });

    test('完成的任务带两首歌', () {
      final task = SongTask.fromJson({
        'status': 'SUCCESS',
        'progress': '100%',
        'data': [
          {
            'title': '毕业歌',
            'duration': 125,
            'cld2AudioUrl': 'https://a/b.m4a',
            'cld2ImageUrl': 'https://a/c.jpg',
          },
          {'title': '第二首', 'duration': '98', 'cld2AudioUrl': 'https://a/d.m4a'},
        ],
      });
      expect(task.isDone, isTrue);
      expect(task.songs.length, 2);
      expect(task.songs.first.durationLabel, '2:05');
      expect(task.songs.first.coverUrl, 'https://a/c.jpg');
      expect(task.songs.last.durationLabel, '1:38');
    });

    test('失败的任务', () {
      final task = SongTask.fromJson({'status': 'FAILURE', 'progress': '0%'});
      expect(task.isFailed, isTrue);
    });

    test('没有音频地址的条目会被丢掉', () {
      final task = SongTask.fromJson({
        'status': 'SUCCESS',
        'data': [
          {'title': '没有地址'},
        ],
      });
      expect(task.songs, isEmpty);
    });
  });
}
