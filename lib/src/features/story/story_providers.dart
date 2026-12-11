import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'data/story_service.dart';
import 'domain/story_models.dart';

part 'story_providers.g.dart';

final _log = Logger('story');

@Riverpod(keepAlive: true)
StoryService storyService(Ref ref) => StoryService();

/// The story screens offer their own retry button, so don't retry silently.
Duration? _noRetry(int retryCount, Object error) => null;

Future<T> _logged<T>(String what, Future<T> Function() load) async {
  try {
    return await load();
  } on Object catch (e, st) {
    _log.warning('$what failed', e, st);
    rethrow;
  }
}

@Riverpod(keepAlive: true, retry: _noRetry)
Future<List<StoryType>> storyIndex(Ref ref, String lang) => _logged(
  'Story index lang=$lang',
  () => ref.watch(storyServiceProvider).index(lang),
);

@Riverpod(retry: _noRetry)
Future<StoryDetail?> storyDetail(Ref ref, int id, String lang) => _logged(
  'Story id=$id lang=$lang',
  () => ref.watch(storyServiceProvider).story(id, lang),
);
