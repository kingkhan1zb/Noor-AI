/// User-owned media metadata and the path convention shared by the storage
/// service and its RLS policies: every object lives under `<owner-id>/`.
library;

class RecordingItem {
  const RecordingItem({
    required this.path,
    required this.name,
    this.createdAt,
  });

  final String path;
  final String name;
  final DateTime? createdAt;

  String get displayName {
    final base = name.contains('.') ? name.substring(0, name.lastIndexOf('.')) : name;
    return base.replaceFirst('recitation_', '').replaceAll('_', ' ');
  }
}

class MediaPaths {
  const MediaPaths._();

  /// Fixed name: the uploaded content type, not the extension, controls how
  /// the public URL is served, so one path works for JPEG/PNG/WebP sources.
  static String avatar(String ownerId) => '$ownerId/avatar.img';

  static String recitationFolder(String ownerId) => ownerId;

  static String recitation(String ownerId, String fileName) =>
      '$ownerId/$fileName';

  /// Stable, sortable name that avoids `:` (illegal in file names on Windows).
  static String recitationFileName(DateTime now) {
    String two(int value) => value.toString().padLeft(2, '0');
    return 'recitation_'
        '${now.year}${two(now.month)}${two(now.day)}_'
        '${two(now.hour)}${two(now.minute)}${two(now.second)}.m4a';
  }
}
