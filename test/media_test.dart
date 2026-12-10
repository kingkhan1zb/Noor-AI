import 'package:flutter_test/flutter_test.dart';
import 'package:noor_ai/domain/entities/media.dart';

void main() {
  test('media paths scope every object to the owner folder', () {
    expect(MediaPaths.avatar('user-1'), 'user-1/avatar.img');
    expect(MediaPaths.recitationFolder('user-1'), 'user-1');
    expect(
      MediaPaths.recitation('user-1', 'recitation_20260115_143000.m4a'),
      'user-1/recitation_20260115_143000.m4a',
    );
  });

  test('recitation file names are sortable and filesystem-safe', () {
    final name = MediaPaths.recitationFileName(DateTime(2026, 1, 15, 14, 3, 7));
    expect(name, 'recitation_20260115_140307.m4a');
    expect(name, isNot(contains(':')));
  });

  test('recording items produce a readable label', () {
    const item = RecordingItem(
      path: 'user-1/recitation_20260115_140307.m4a',
      name: 'recitation_20260115_140307.m4a',
    );
    expect(item.displayName, '20260115 140307');
  });
}
