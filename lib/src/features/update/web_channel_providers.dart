import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'domain/update_channel.dart';
import 'domain/web_channel.dart';

part 'web_channel_providers.g.dart';

/// The channel of the running web build; null hides the channel switch.
@Riverpod(keepAlive: true)
UpdateChannel? webChannel(Ref ref) => webChannelOf(
  isWeb: kIsWeb,
  define: const String.fromEnvironment('CHANNEL'),
);
