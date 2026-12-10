/// Android quick intake (MainActivity.kt): text shared to the app ('share', the text) and the launcher shortcuts
/// ('shortcut', 'new' | 'horary'). Elsewhere nothing arrives.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('phalit/intake');

/// Calls [on] with what the app was opened with, then with each later share or shortcut.
void listenIntake(void Function(String kind, String value) on) {
  if (defaultTargetPlatform != TargetPlatform.android || kIsWeb) return;
  void take(Object? a) {
    if (a is Map && a['kind'] is String && a['value'] is String) on(a['kind'] as String, a['value'] as String);
  }

  _channel.setMethodCallHandler((c) async => c.method == 'intake' ? take(c.arguments) : null);
  _channel.invokeMethod<Object?>('initial').then(take, onError: (_) {}); // no channel (tests): nothing
}
