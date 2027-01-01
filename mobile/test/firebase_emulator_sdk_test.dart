import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:skinsight_ai/api.dart';
import 'package:skinsight_ai/firebase_session.dart';

import 'support/firebase_sdk_loader_stub.dart'
    if (dart.library.js_interop) 'support/firebase_sdk_loader_web.dart';

void main() {
  const emulator = bool.fromEnvironment('SKINSIGHT_FIREBASE_EMULATOR');
  test(
    'Firebase SDK signup, logout, login, token and research API header',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await loadTestSdk();
      final session = FirebaseSession();
      await session.initialize();
      expect(session.isReady, isTrue, reason: session.initializationFailure);
      final email =
          'flutter-${DateTime.now().microsecondsSinceEpoch}@example.invalid';
      const password = 'Local-emulator-test-passphrase!';
      try {
        final created = await session.authenticate(
          email: email,
          password: password,
          name: 'Emulator Researcher',
        );
        expect(created.email, email);
        expect(await session.idToken(), isNotEmpty);
        await session.signOut();
        expect(session.account, isNull);
        await expectLater(
          session.authenticate(email: email, password: 'bad-password'),
          throwsA(isA<ApiException>()),
        );
        final logged = await session.authenticate(
          email: email,
          password: password,
        );
        expect(logged.email, email);
        final api = HttpAssessmentApi(
          auth: session,
          client: MockClient((request) async {
            expect(
              request.headers['Authorization'] ??
                  request.headers['authorization'],
              startsWith('Bearer '),
            );
            expect(
              request.headers['X-Research-Consent'] ??
                  request.headers['x-research-consent'],
              'academic-only',
            );
            return http.Response(
              jsonEncode({
                'id': 'test',
                'created_at': '2027-01-01T00:00:00Z',
                'status': 'unavailable',
                'message': 'Synthetic SDK test',
                'quality': {
                  'decision': 'pass',
                  'skin_presence': 'unverified',
                  'width': 320,
                  'height': 320,
                  'brightness': 130,
                  'contrast': 28,
                  'sharpness': 100,
                  'warnings': [],
                },
                'research_only': true,
              }),
              200,
            );
          }),
        );
        final result = await api.analyzeResearch(Uint8List.fromList([1, 2, 3]));
        expect(result.prediction, isNull);
        await session.resetPassword(
          email,
        ); // Auth emulator records the OOB email, not real mail.
      } finally {
        await FirebaseAuth.instanceFor(app: Firebase.app('demo-skinsight'))
            .currentUser
            ?.delete();
        await session.signOut();
      }
    },
    skip: !emulator,
  );
}
