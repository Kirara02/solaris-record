import 'persist_storage_none.dart'
    if (dart.library.js_interop) 'persist_storage_web.dart'
    as platform;

/// Asks a browser not to evict this site's data when space runs short. It may
/// say no, and some ask the user. Does nothing on native platforms.
Future<void> requestPersistentStorage() => platform.requestPersistentStorage();
