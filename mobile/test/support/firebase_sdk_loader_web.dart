// Optional web-test-only loader for a locally bundled official Firebase SDK.
// No influence on app builds. Normally FlutterFire loads its versioned CDN.
import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:firebase_core_web/firebase_core_web.dart';
import 'package:firebase_auth_web/firebase_auth_web.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';

@JS('document')
external JSObject get document;

Future<void> loadTestSdk() async {
  const url = String.fromEnvironment('SKINSIGHT_TEST_FIREBASE_SDK_URL');
  if (url.isEmpty) {
    FirebaseCoreWeb.registerWith(webPluginRegistrar);
    FirebaseAuthWeb.registerWith(webPluginRegistrar);
    return;
  }
  final uri = Uri.parse(url);
  if (uri.scheme != 'http' || uri.host != '127.0.0.1') {
    throw StateError('Test SDK fixture must be served on loopback.');
  }
  final loaded = Completer<void>();
  final script = document.callMethod<JSObject>(
    'createElement'.toJS,
    'script'.toJS,
  );
  script.setProperty('src'.toJS, url.toJS);
  script.setProperty(
    'onload'.toJS,
    ((JSAny? _) {
      loaded.complete();
    }).toJS,
  );
  script.setProperty(
    'onerror'.toJS,
    ((JSAny? _) {
      loaded.completeError(
        StateError('Local official Firebase SDK test bundle could not load.'),
      );
    }).toJS,
  );
  document
      .getProperty<JSObject>('head'.toJS)
      .callMethod<JSAny?>('appendChild'.toJS, script);
  await loaded.future.timeout(const Duration(seconds: 10));
  FirebaseCoreWeb.registerWith(webPluginRegistrar);
  FirebaseAuthWeb.registerWith(webPluginRegistrar);
}
