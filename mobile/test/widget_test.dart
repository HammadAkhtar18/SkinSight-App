import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skinsight_ai/api.dart';
import 'package:skinsight_ai/main.dart';

class FakeApi implements AssessmentApi {
  @override
  String get endpoint => 'http://127.0.0.1:8000';
  @override
  Future<bool> health() async => false;
  @override
  Future<Assessment> analyze(Uint8List bytes) async =>
      throw UnimplementedError();
}

Map<String, dynamic> response({
  String status = 'unavailable',
  Object? prediction,
  Object? confidence,
}) => {
  'id': 'r1',
  'created_at': '2027-01-01T00:00:00Z',
  'status': status,
  'message': 'No validated model connected.',
  'quality': {
    'decision': 'pass',
    'skin_presence': 'unverified',
    'width': 320,
    'height': 320,
    'brightness': 130.0,
    'contrast': 20.0,
    'sharpness': 30.0,
    'warnings': <String>[],
  },
  'prediction': prediction,
  'confidence': confidence,
  'research_only': true,
  'model_version': null,
};
void main() {
  test('no prediction or confidence can leak from unavailable result', () {
    final a = Assessment.fromJson(
      response(prediction: 'Acne', confidence: .99),
    );
    expect(a.prediction, isNull);
    expect(a.confidence, isNull);
  });
  test('unverified research claim is converted to unknown', () {
    final a = Assessment.fromJson(
      response(status: 'research_result', prediction: 'Acne', confidence: .99),
    );
    expect(a.status, 'unknown');
    expect(a.prediction, isNull);
  });
  testWidgets('navigation and safe status workflow at phone width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(SkinSightApp(api: FakeApi(), skipIntro: true));
    await tester.pumpAndSettle();
    expect(find.text('Start scan'), findsOneWidget);
    await tester.ensureVisible(find.text('Start scan'));
    await tester.tap(find.text('Start scan'));
    await tester.pumpAndSettle();
    expect(find.text('Scan your image'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Analyze image'),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.text('Condition library'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'vitiligo');
    await tester.pumpAndSettle();
    expect(find.text('Vitiligo'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'acne');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bookmark label'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Saved'));
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(find.text('Acne'), findsOneWidget);
    await tester.tap(find.text('Acne'));
    await tester.pumpAndSettle();
    expect(find.text('PACIFICRM RESEARCH LABEL'), findsOneWidget);
    await tester.ensureVisible(find.text('Got it'));
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('No saved reports'), findsOneWidget);
    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check connection'));
    await tester.pumpAndSettle();
    expect(
      find.text('Backend connected · classifier not ready'),
      findsOneWidget,
    );
  });
  testWidgets('splash, signup, session, sign-out workflow', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = FakeAccountApi();
    await tester.pumpWidget(SkinSightApp(api: api));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(4));
    for (final item in [
      (0, 'Test researcher'),
      (1, 'test@example.invalid'),
      (2, 'test-passphrase-123'),
      (3, 'test-passphrase-123'),
    ]) {
      await tester.ensureVisible(fields.at(item.$1));
      await tester.enterText(fields.at(item.$1), item.$2);
    }
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(api.account?.email, 'test@example.invalid');
    expect(find.text('Start scan'), findsOneWidget);
    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sign out'));
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(api.account, isNull);
    expect(find.text('Welcome back'), findsOneWidget);
  });
  testWidgets('compact phone supports capture guide and layered report', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(SkinSightApp(api: FakeApi(), skipIntro: true));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Start scan'));
    await tester.tap(find.text('Start scan'));
    await tester.pumpAndSettle();
    expect(find.text('Live camera'), findsOneWidget);
    expect(find.text('Upload photo'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Capture guide'));
    await tester.tap(find.byTooltip('Capture guide'));
    await tester.pumpAndSettle();
    expect(find.text('01 · Even light'), findsOneWidget);
    await tester.ensureVisible(find.text('Got it'));
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Overview'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Preview sample report'));
    await tester.tap(find.text('Preview sample report'));
    await tester.pumpAndSettle();
    expect(find.text('STOPPED'), findsOneWidget);
    expect(find.text('SKIPPED'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('wide workspace navigation and research policy remain intact', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(SkinSightApp(api: FakeApi(), skipIntro: true));
    await tester.pumpAndSettle();
    expect(find.text('WORKSPACE'), findsOneWidget);
    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();
    expect(find.text('Scan your image'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
    expect(tester.takeException(), isNull);
  });
  testWidgets('home guide and assessment explanation are interactive', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(SkinSightApp(api: FakeApi(), skipIntro: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Photo guide'));
    await tester.pumpAndSettle();
    expect(find.text('01 · Even light'), findsOneWidget);
    await tester.ensureVisible(find.text('Got it'));
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    final how = find.text('How assessment works');
    await tester.ensureVisible(how);
    await tester.tap(how);
    await tester.pumpAndSettle();
    expect(find.text('2. Skin relevance'), findsOneWidget);
    expect(find.text('3. Research classification'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('restored account enters workspace after splash', (tester) async {
    final api = FakeAccountApi();
    api.account = const AccountSession(
      name: 'Restored Researcher',
      email: 'restored@example.invalid',
    );
    await tester.pumpWidget(SkinSightApp(api: api));
    await tester.pumpAndSettle();
    expect(find.text('Start scan'), findsOneWidget);
    expect(find.text('Hi, Restored'), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
  });
  testWidgets('unconfigured Firebase is explicit and guest remains available', (
    tester,
  ) async {
    await tester.pumpWidget(SkinSightApp(api: HttpAssessmentApi()));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Firebase setup is required before account sign-in. Guest mode is available.',
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Continue as guest'));
    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();
    expect(find.text('Start scan'), findsOneWidget);
  });
  test('experimental observations remain separate from medical prediction', () {
    final j = response(
      status: 'research_unvalidated',
      prediction: 'Acne',
      confidence: .99,
    );
    (j['quality'] as Map)['skin_presence'] = 'experimental_gate_passed';
    j['model_observations'] = [
      {'model': 'PacificRM ViT-Base', 'label': 'Acne', 'raw_score': .91},
    ];
    final a = Assessment.fromJson(j);
    expect(a.prediction, isNull);
    expect(a.confidence, isNull);
    expect(a.modelObservations.single['label'], 'Acne');
  });
}

class FakeAccountApi extends FakeApi implements AccountApi {
  @override
  AccountSession? account;
  @override
  Future<AccountSession> authenticate({
    required String email,
    required String password,
    String? name,
  }) async {
    account = AccountSession(name: name ?? 'Test researcher', email: email);
    return account!;
  }

  @override
  Future<void> signOut() async {
    account = null;
  }
}
