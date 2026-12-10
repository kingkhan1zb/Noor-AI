import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/entities/media.dart';
import '../../../state/audio_controller.dart';
import '../../../state/media_controller.dart';

class RecitationsScreen extends StatelessWidget {
  const RecitationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final media = context.watch<MediaController>();
    final audio = context.watch<AudioController>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My recitations'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: media.available && !media.busy ? media.load : null,
          ),
        ],
      ),
      body: !media.available
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.cloud_off_outlined,
                        size: 48, color: theme.colorScheme.primary),
                    const SizedBox(height: 16),
                    Text(
                      'Media storage is not configured',
                      style: theme.textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add SUPABASE_URL and a Supabase publishable key to .env, then restart the app.',
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: <Widget>[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(Icons.mic_none, color: theme.colorScheme.primary),
                            const SizedBox(width: 8),
                            Text('Practice recording',
                                style: theme.textTheme.titleMedium),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Record your own recitation for private playback. '
                          'Audio is never uploaded to the AI companion and is '
                          'not used as Qur’anic source text.',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        if (media.isRecording)
                          Row(
                            children: <Widget>[
                              Icon(Icons.fiber_manual_record,
                                  color: theme.colorScheme.error),
                              const SizedBox(width: 8),
                              Text('Recording…', style: theme.textTheme.titleSmall),
                            ],
                          )
                        else
                          FilledButton.icon(
                            onPressed: media.busy || !media.recordingSupported
                                ? null
                                : media.startRecording,
                            icon: const Icon(Icons.mic),
                            label: const Text('Start recording'),
                          ),
                        if (!media.recordingSupported) ...<Widget>[
                          const SizedBox(height: 8),
                          Text(
                            'Recording is available in the mobile apps only.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                        if (media.isRecording) ...<Widget>[
                          const SizedBox(height: 12),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: media.busy
                                      ? null
                                      : media.stopAndUploadRecording,
                                  icon: const Icon(Icons.stop),
                                  label: const Text('Stop & save'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              TextButton(
                                onPressed: media.busy ? null : media.cancelRecording,
                                child: const Text('Cancel'),
                              ),
                            ],
                          ),
                        ],
                        if (media.error != null) ...<Widget>[
                          const SizedBox(height: 12),
                          Text(media.error!,
                              style: TextStyle(color: theme.colorScheme.error)),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text('Saved recordings', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                if (media.busy && media.recordings.isEmpty)
                  const Center(child: CircularProgressIndicator())
                else if (media.recordings.isEmpty)
                  Text(
                    'Nothing saved yet. Record a passage and it will appear here.',
                    style: theme.textTheme.bodyMedium,
                  )
                else
                  ...media.recordings.map(
                    (item) => Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              theme.colorScheme.primary.withValues(alpha: .14),
                          child: Icon(Icons.graphic_eq,
                              color: theme.colorScheme.primary),
                        ),
                        title: Text(item.displayName),
                        subtitle: Text(
                          item.createdAt == null
                              ? 'Private recording'
                              : 'Saved ${item.createdAt!.toLocal()}',
                          maxLines: 1,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            if (audio.label == item.displayName && audio.playing)
                              Icon(Icons.equalizer,
                                  color: theme.colorScheme.primary),
                            IconButton(
                              tooltip: 'Play',
                              icon: const Icon(Icons.play_arrow),
                              onPressed: () async {
                                final url = await media.signedUrl(item);
                                if (url != null && context.mounted) {
                                  await context.read<AudioController>().playUrl(
                                        url,
                                        label: item.displayName,
                                      );
                                }
                              },
                            ),
                            IconButton(
                              tooltip: 'Delete',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _confirmDelete(context, media, item),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    MediaController media,
    RecordingItem item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete recording?'),
        content: const Text('This cannot be undone.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) await media.deleteRecording(item);
  }
}
