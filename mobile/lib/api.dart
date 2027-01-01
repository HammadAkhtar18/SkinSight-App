import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

const supportedClasses = <String>[
  'Acne',
  'Actinic Keratosis',
  'Benign Tumors',
  'Bullous',
  'Candidiasis',
  'Drug Eruption',
  'Eczema',
  'Infestations / Bites',
  'Lichen',
  'Lupus',
  'Moles',
  'Psoriasis',
  'Rosacea',
  'Seborrheic Keratoses',
  'Skin Cancer',
  'Sun / Sunlight Damage',
  'Tinea',
  'Vascular Tumors',
  'Vasculitis',
  'Vitiligo',
  'Warts',
];
const disclaimer =
    'Academic prototype, not a diagnosis. Only a qualified dermatologist can assess a skin condition.';
const maxImageBytes = 8 * 1024 * 1024;

class Assessment {
  final String id, status, message, qualityDecision, skinPresence;
  final DateTime date;
  final int width, height;
  final double brightness, contrast, sharpness;
  final List<String> warnings;
  final String? prediction, modelVersion;
  final double? confidence;
  final List<Map<String, dynamic>> pipelineStages, modelObservations;
  const Assessment({
    required this.id,
    required this.status,
    required this.message,
    required this.date,
    required this.qualityDecision,
    required this.skinPresence,
    required this.width,
    required this.height,
    required this.brightness,
    required this.contrast,
    required this.sharpness,
    required this.warnings,
    this.prediction,
    this.confidence,
    this.modelVersion,
    this.pipelineStages = const [],
    this.modelObservations = const [],
  });
  factory Assessment.fromJson(Map<String, dynamic> j) {
    final q = j['quality'] as Map<String, dynamic>;
    final status = j['status'] as String;
    final candidate = j['prediction'];
    final p = j['confidence'];
    final verified =
        status == 'research_result' &&
        j['research_only'] == true &&
        candidate is String &&
        supportedClasses.contains(candidate) &&
        p is num &&
        p.isFinite &&
        p >= 0 &&
        p <= 1 &&
        q['skin_presence'] == 'verified_by_research_engine' &&
        q['decision'] == 'pass' &&
        j['model_version'] is String &&
        (j['model_version'] as String).isNotEmpty;
    final known = [
      'rejected',
      'retake',
      'unavailable',
      'unknown',
      'research_gate_rejected',
      'research_unvalidated',
    ].contains(status);
    final experimental =
        status == 'research_unvalidated' &&
        j['research_only'] == true &&
        q['decision'] == 'pass' &&
        q['skin_presence'] == 'experimental_gate_passed';
    final stageData = j['pipeline_stages'];
    final stages = stageData is List
        ? stageData
              .whereType<Map>()
              .map((m) => Map<String, dynamic>.from(m))
              .where(
                (m) =>
                    m['name'] is String &&
                    m['state'] is String &&
                    m['detail'] is String,
              )
              .take(3)
              .toList()
        : <Map<String, dynamic>>[];
    final observationData = j['model_observations'];
    final observations = experimental && observationData is List
        ? observationData
              .whereType<Map>()
              .map((m) => Map<String, dynamic>.from(m))
              .where(
                (m) =>
                    supportedClasses.contains(m['label']) &&
                    m['model'] is String &&
                    m['raw_score'] is num &&
                    (m['raw_score'] as num).isFinite &&
                    (m['raw_score'] as num) >= 0 &&
                    (m['raw_score'] as num) <= 1,
              )
              .take(2)
              .toList()
        : <Map<String, dynamic>>[];
    return Assessment(
      id: j['id'] as String,
      date: DateTime.parse(j['created_at'] as String),
      status: verified
          ? 'research_result'
          : known
          ? status
          : 'unknown',
      message: verified || known
          ? j['message'] as String
          : 'Unable to identify a supported category reliably.',
      qualityDecision: q['decision'] as String,
      skinPresence: q['skin_presence'] as String,
      width: q['width'] as int,
      height: q['height'] as int,
      brightness: (q['brightness'] as num).toDouble(),
      contrast: (q['contrast'] as num).toDouble(),
      sharpness: (q['sharpness'] as num).toDouble(),
      warnings: (q['warnings'] as List).cast<String>(),
      prediction: verified ? candidate : null,
      confidence: verified ? p.toDouble() : null,
      modelVersion: verified ? j['model_version'] as String : null,
      pipelineStages: stages,
      modelObservations: observations,
    );
  }
  String get title => switch (status) {
    'rejected' => 'Retake required',
    'retake' => 'Improve image quality',
    'unavailable' => 'Model not connected',
    'research_result' => 'Research estimate',
    'unknown' => 'Unable to identify',
    'research_gate_rejected' => 'Skin relevance not established',
    'research_unvalidated' => 'Experimental model outputs',
    _ => 'Analysis unavailable',
  };
}

class ApiException implements Exception {
  final String message;
  const ApiException(this.message);
  @override
  String toString() => message;
}

abstract interface class AssessmentApi {
  Future<Assessment> analyze(Uint8List bytes);
  Future<bool> health();
  String get endpoint;
}

class AccountSession {
  final String token, name, email;
  const AccountSession({
    required this.token,
    required this.name,
    required this.email,
  });
  factory AccountSession.fromJson(Map<String, dynamic> j) {
    final a = j['account'] as Map<String, dynamic>;
    return AccountSession(
      token: j['access_token'] as String,
      name: a['name'] as String,
      email: a['email'] as String,
    );
  }
}

abstract interface class AccountApi {
  AccountSession? get account;
  Future<AccountSession> authenticate({
    required String email,
    required String password,
    String? name,
  });
  Future<void> signOut();
}

class HttpAssessmentApi implements AssessmentApi, AccountApi {
  @override
  AccountSession? account;
  List<String> pretrainedModels = [];
  @override
  final String endpoint;
  final http.Client client;
  HttpAssessmentApi({
    this.endpoint = const String.fromEnvironment(
      'SKINSIGHT_API_URL',
      defaultValue: 'http://127.0.0.1:8000',
    ),
    http.Client? client,
  }) : client = client ?? http.Client();
  Uri _uri(String route) {
    final u = Uri.parse(endpoint);
    if (!['http', 'https'].contains(u.scheme) ||
        u.host.isEmpty ||
        u.userInfo.isNotEmpty ||
        u.hasQuery ||
        u.hasFragment) {
      throw const ApiException('Invalid backend address.');
    }
    if (u.scheme == 'http' &&
        !['127.0.0.1', 'localhost', '10.0.2.2'].contains(u.host)) {
      throw const ApiException('Remote backends must use HTTPS.');
    }
    return u.resolve('${u.path.endsWith('/') ? u.path : '${u.path}/'}$route');
  }

  @override
  Future<bool> health() async {
    final r = await client
        .get(_uri('v1/health'))
        .timeout(const Duration(seconds: 8));
    if (r.statusCode != 200) throw const ApiException('Backend unavailable.');
    final data = jsonDecode(r.body) as Map;
    pretrainedModels = (data['pretrained_models'] as List? ?? [])
        .map((e) => e.toString())
        .toList();
    return data['model_ready'] == true || data['pretrained_ready'] == true;
  }

  @override
  Future<AccountSession> authenticate({
    required String email,
    required String password,
    String? name,
  }) async {
    final r = await client
        .post(
          _uri(name == null ? 'v1/auth/login' : 'v1/auth/signup'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'email': email,
            'password': password,
            'name': ?name,
          }),
        )
        .timeout(const Duration(seconds: 15));
    if (r.statusCode == 401) {
      throw const ApiException('Email or password is incorrect.');
    }
    if (r.statusCode == 409) {
      throw const ApiException('Account already exists. Try signing in.');
    }
    if (r.statusCode == 429) {
      throw const ApiException('Too many attempts. Try again in a minute.');
    }
    if (r.statusCode != 200 && r.statusCode != 201) {
      throw const ApiException(
        'Unable to create a session. Check details or backend.',
      );
    }
    account = AccountSession.fromJson(
      jsonDecode(r.body) as Map<String, dynamic>,
    );
    return account!;
  }

  @override
  Future<void> signOut() async {
    final previous = account;
    account = null;
    if (previous == null) return;
    try {
      await client
          .post(
            _uri('v1/auth/logout'),
            headers: {'Authorization': 'Bearer ${previous.token}'},
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      /* local session is cleared even if server cannot be reached */
    }
  }

  Future<Assessment> analyzeResearch(Uint8List bytes) =>
      _analyze(bytes, research: true);
  Future<Assessment> _analyze(Uint8List bytes, {bool research = false}) async {
    if (research && account == null) {
      throw const ApiException('Sign in for experimental model analysis.');
    }
    if (bytes.isEmpty || bytes.length > maxImageBytes) {
      throw const ApiException('Choose an image smaller than 8 MB.');
    }
    final r = await client
        .post(
          _uri('v1/assess'),
          headers: {
            'Content-Type': 'application/octet-stream',
            if (research) 'Authorization': 'Bearer ${account!.token}',
            if (research) 'X-Research-Consent': 'academic-only',
          },
          body: bytes,
        )
        .timeout(const Duration(seconds: 90));
    if (r.statusCode == 401) {
      throw const ApiException('Your session expired. Sign in again.');
    }
    if (r.statusCode == 413) {
      throw const ApiException(
        'Image is too large. Choose an image under 8 MB.',
      );
    }
    if (r.statusCode == 422 || r.statusCode == 415) {
      throw const ApiException('Unsupported image. Choose JPEG, PNG or WebP.');
    }
    if (r.statusCode != 200) {
      throw const ApiException(
        'Analysis service unavailable. Please try again.',
      );
    }
    try {
      return Assessment.fromJson(jsonDecode(r.body) as Map<String, dynamic>);
    } catch (_) {
      throw const ApiException(
        'Invalid response from the research server. No result was displayed.',
      );
    }
  }

  @override
  Future<Assessment> analyze(Uint8List bytes) => _analyze(bytes);
}
