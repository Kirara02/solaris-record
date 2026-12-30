import 'url_strategy_none.dart'
    if (dart.library.js_interop) 'url_strategy_web.dart'
    as platform;

/// Gives the web build plain path URLs (`/explore/guide`, no `#`). The host
/// must answer unknown paths with `index.html`. Does nothing on native
/// platforms. Call before the first frame.
void configureUrlStrategy() => platform.configureUrlStrategy();
