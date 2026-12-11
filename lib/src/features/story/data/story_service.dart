import 'dart:convert';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../../info/data/encore_info_service.dart';
import '../../info/domain/encore_links.dart';
import '../domain/story_models.dart';

/// Loads the story archive from the community encore.moe API. Responses are
/// cached on disk for three days and an expired copy still serves when the
/// network is down. Unofficial endpoint: every failure is an exception the UI
/// turns into a retry state.
class StoryService {
  StoryService({Future<String> Function(String url)? loadJson})
    : _loadJson = loadJson ?? _loadViaCache;

  final Future<String> Function(String url) _loadJson;

  static final _cache = CacheManager(
    Config('encore_story', stalePeriod: const Duration(days: 3)),
  );

  static Future<String> _loadViaCache(String url) async {
    try {
      return await (await _cache.getSingleFile(url)).readAsString();
    } on Object {
      final old = await _cache.getFileFromCache(url);
      if (old == null) rethrow;
      return old.file.readAsString();
    }
  }

  static String _url(String lang, [int? id]) =>
      '${EncoreInfoService.apiBase}/'
      '${encoreLanguages.contains(lang) ? lang : 'en'}/story'
      '${id == null ? '' : '/$id'}';

  Future<List<StoryType>> index(String lang) async =>
      parseStoryIndex(jsonDecode(await _loadJson(_url(lang))));

  /// One story in [lang]; null when the answer is not a story.
  Future<StoryDetail?> story(int id, String lang) async =>
      parseStoryDetail(jsonDecode(await _loadJson(_url(lang, id))));
}
