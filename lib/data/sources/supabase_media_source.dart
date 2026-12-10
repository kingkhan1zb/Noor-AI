import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/env.dart';
import '../../domain/entities/media.dart';

/// Thin wrapper around Supabase Storage. Firebase still owns identity and
/// application data; Supabase only holds the two user-media buckets.
///
/// Every object is stored under `<supabase-user-id>/`, which is the contract
/// enforced by `supabase/migrations/001_storage_buckets.sql`.
class SupabaseMediaSource {
  SupabaseMediaSource({required this.enabled})
      : _client = enabled ? Supabase.instance.client : null;

  final bool enabled;
  final SupabaseClient? _client;

  String get ownerId => _client?.auth.currentUser?.id ?? '';

  bool get hasOwner => ownerId.isNotEmpty;

  StorageFileApi get _avatars {
    final client = _client;
    if (client == null) throw StateError('Supabase storage is not configured.');
    return client.storage.from(EnvConfig.supabaseAvatarsBucket);
  }

  StorageFileApi get _recitations {
    final client = _client;
    if (client == null) throw StateError('Supabase storage is not configured.');
    return client.storage.from(EnvConfig.supabaseRecitationsBucket);
  }

  // --- Avatar (public bucket, so no signed URL needed) ---------------------

  String? avatarPublicUrl({String? cacheNonce}) {
    final owner = ownerId;
    if (owner.isEmpty) return null;
    return _avatars.getPublicUrl(
      MediaPaths.avatar(owner),
      cacheNonce: cacheNonce,
    );
  }

  Future<void> uploadAvatar({
    required List<int> bytes,
    required String contentType,
  }) async {
    final owner = ownerId;
    if (owner.isEmpty) throw StateError('No Supabase storage identity.');
    await _avatars.uploadBinary(
      MediaPaths.avatar(owner),
      Uint8List.fromList(bytes),
      fileOptions: FileOptions(contentType: contentType, upsert: true),
    );
  }

  Future<void> deleteAvatar() async {
    final owner = ownerId;
    if (owner.isEmpty) return;
    await _avatars.remove(<String>[MediaPaths.avatar(owner)]);
  }

  // --- Recitations (private bucket, read through short-lived signed URLs) --

  Future<List<RecordingItem>> listRecordings() async {
    final owner = ownerId;
    if (owner.isEmpty) return const <RecordingItem>[];
    final objects = await _recitations.list(
      path: MediaPaths.recitationFolder(owner),
      searchOptions: const SearchOptions(
        limit: 100,
        sortBy: SortBy(column: 'name', order: 'desc'),
      ),
    );
    return objects
        .where((object) => object.id != null)
        .map(
          (object) => RecordingItem(
            path: '$owner/${object.name}',
            name: object.name,
            createdAt: DateTime.tryParse(object.createdAt ?? ''),
          ),
        )
        .toList(growable: false);
  }

  Future<void> uploadRecording({
    required List<int> bytes,
    required String fileName,
    required String contentType,
  }) async {
    final owner = ownerId;
    if (owner.isEmpty) throw StateError('No Supabase storage identity.');
    await _recitations.uploadBinary(
      MediaPaths.recitation(owner, fileName),
      Uint8List.fromList(bytes),
      fileOptions: FileOptions(contentType: contentType, upsert: false),
    );
  }

  Future<String> signedRecordingUrl(String path, {int expiresIn = 300}) =>
      _recitations.createSignedUrl(path, expiresIn);

  Future<void> deleteRecording(String path) => _recitations.remove(<String>[path]);
}
