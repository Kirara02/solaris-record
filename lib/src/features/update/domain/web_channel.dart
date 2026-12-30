import 'update_channel.dart';

/// Where each channel of the web version lives (see `deploy-web.yml`).
String webChannelUrl(UpdateChannel channel) => switch (channel) {
  UpdateChannel.stable => 'https://solaris-record.kirara-dev.my.id',
  UpdateChannel.nightly => 'https://solaris-record-nightly.kirara-dev.my.id',
};

/// The web channel this build was made for, or null when it has none: a native
/// build, or a web build the deploy workflow didn't make ([define] is its
/// `--dart-define=CHANNEL`).
UpdateChannel? webChannelOf({required bool isWeb, required String define}) =>
    isWeb && define.isNotEmpty ? UpdateChannel.parse(define) : null;
