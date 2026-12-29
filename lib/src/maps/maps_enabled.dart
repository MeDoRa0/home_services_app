import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _androidKey = String.fromEnvironment('GOOGLE_MAPS_ANDROID_KEY');
const _iosKey = String.fromEnvironment('GOOGLE_MAPS_IOS_KEY');

/// Whether this build has a Google Maps key. Without one the map would be
/// empty, so everything that opens it is hidden.
final mapsEnabledProvider = Provider<bool>(
  (ref) => switch (defaultTargetPlatform) {
    TargetPlatform.android => _androidKey.isNotEmpty,
    TargetPlatform.iOS => _iosKey.isNotEmpty,
    _ => false,
  },
);
