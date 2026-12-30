import 'dart:js_interop';

import 'package:logging/logging.dart';

@JS('navigator.storage')
external _StorageManager? get _storage;

extension type _StorageManager(JSObject _) implements JSObject {
  external JSPromise<JSBoolean> persist();
}

Future<void> requestPersistentStorage() async {
  try {
    final granted = await _storage?.persist().toDart;
    Logger('storage').info('Persistent storage granted=${granted?.toDart}');
  } on Object catch (e) {
    Logger('storage').warning('Persistent storage request failed: $e');
  }
}
