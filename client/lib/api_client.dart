import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import 'models.dart';

/// Thin HTTP client for the SGT backend (FastAPI, per the roadmap).
///
/// Swap [baseUrl] via [ApiClient.configure] (e.g. from a login flow or a
/// build-time --dart-define) — nothing else in the app needs to change.
/// Every call is best-effort: on failure it throws ApiException, which
/// ClientDataProvider catches and turns into an offline/error state
/// rather than a crash.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  String baseUrl = 'https://api.sgt-patrol.example.com';
  String? authToken;
  String? siteId;

  static const _timeout = Duration(seconds: 8);

  void configure({required String baseUrl, String? authToken, String? siteId}) {
    this.baseUrl = baseUrl;
    this.authToken = authToken;
    this.siteId = siteId;
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (authToken != null) 'Authorization': 'Bearer $authToken',
      };

  Uri _uri(String path, [Map<String, String>? query]) {
    final q = {if (siteId != null) 'site_id': siteId!, ...?query};
    return Uri.parse('$baseUrl$path').replace(queryParameters: q.isEmpty ? null : q);
  }

  Future<Map<String, dynamic>> _get(String path, [Map<String, String>? query]) async {
    try {
      final res = await http.get(_uri(path, query), headers: _headers).timeout(_timeout);
      if (res.statusCode != 200) {
        throw ApiException('Request to $path failed', statusCode: res.statusCode);
      }
      return jsonDecode(res.body) as Map<String, dynamic>;
    } on TimeoutException {
      throw ApiException('Request to $path timed out');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Request to $path failed: $e');
    }
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    try {
      final res = await http
          .post(_uri(path), headers: _headers, body: jsonEncode(body))
          .timeout(_timeout);
      if (res.statusCode != 200 && res.statusCode != 201) {
        throw ApiException('Request to $path failed', statusCode: res.statusCode);
      }
      return jsonDecode(res.body) as Map<String, dynamic>;
    } on TimeoutException {
      throw ApiException('Request to $path timed out');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Request to $path failed: $e');
    }
  }

  // ── endpoints ──
  // Paths are a proposed contract, not something the backend implements
  // yet (FastAPI backend is still on the roadmap) — adjust to match
  // whatever it actually exposes once built.

  Future<SiteStatus> fetchStatus() async {
    final j = await _get('/api/client/status');
    return SiteStatus(
      siteName: j['site_name'] as String? ?? 'Unknown site',
      patrolState: _parsePatrolState(j['patrol_state'] as String?),
      lastPatrolCompleted: _parseTime(j['last_patrol_completed']),
      nextPatrol: _parseTime(j['next_patrol']),
      droneLat: (j['drone_lat'] as num?)?.toDouble(),
      droneLng: (j['drone_lng'] as num?)?.toDouble(),
    );
  }

  Future<List<ClientAlert>> fetchAlerts({int limit = 50}) async {
    final j = await _get('/api/client/alerts', {'limit': '$limit'});
    final list = (j['alerts'] as List?) ?? const [];
    return list.map((x) {
      final m = x as Map<String, dynamic>;
      return ClientAlert(
        id: m['id'] as String,
        title: m['title'] as String,
        action: m['action'] as String? ?? '',
        time: _parseTime(m['time']) ?? DateTime.now(),
        resolved: m['resolved'] as bool? ?? false,
      );
    }).toList();
  }

  Future<WeeklySummary> fetchSummary() async {
    final j = await _get('/api/client/summary');
    final respSecs = j['avg_response_seconds'] as int? ?? 0;
    return WeeklySummary(
      patrolsRun: j['patrols_run'] as int? ?? 0,
      incidentsLogged: j['incidents_logged'] as int? ?? 0,
      alertsSentToClient: j['alerts_sent'] as int? ?? 0,
      averageResponseTime: Duration(seconds: respSecs),
    );
  }

  /// Registers this device's FCM token against the site so the backend
  /// can push alert notifications to it. Safe to call repeatedly (e.g.
  /// on every app start) — the backend should upsert by token.
  Future<void> registerPushToken(String fcmToken) async {
    await _post('/api/client/push-token', {'token': fcmToken});
  }

  /// Client-triggered "request a check" — the panic-style button
  /// mentioned in the original screen plan. Optional to wire up.
  Future<void> requestCheck() async {
    await _post('/api/client/request-check', {});
  }

  PatrolState _parsePatrolState(String? s) {
    switch (s) {
      case 'on_site':
        return PatrolState.onSite;
      case 'patrolling':
        return PatrolState.patrolling;
      case 'standby':
        return PatrolState.standby;
      default:
        return PatrolState.offline;
    }
  }

  DateTime? _parseTime(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse(v as String);
  }
}
