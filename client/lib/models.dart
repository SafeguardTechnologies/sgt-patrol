import 'dart:async';
import 'package:flutter/foundation.dart';

import 'api_client.dart';

/// Plain-language alert for a client to read — no class names, no
/// confidence scores, no zone-sensitivity jargon. That reasoning lives
/// entirely on the operator side (AlertEngine in the main app); by the
/// time something reaches here it's already been through that filter.
class ClientAlert {
  final String id;
  final String title; // e.g. "Person detected near east perimeter"
  final String action; // e.g. "Drone dispatched — operator reviewing"
  final DateTime time;
  final bool resolved;

  const ClientAlert({
    required this.id,
    required this.title,
    required this.action,
    required this.time,
    this.resolved = false,
  });
}

enum PatrolState { onSite, patrolling, standby, offline }

class SiteStatus {
  final String siteName;
  final PatrolState patrolState;
  final DateTime? lastPatrolCompleted;
  final DateTime? nextPatrol;
  final double? droneLat;
  final double? droneLng;

  const SiteStatus({
    required this.siteName,
    required this.patrolState,
    this.lastPatrolCompleted,
    this.nextPatrol,
    this.droneLat,
    this.droneLng,
  });
}

class WeeklySummary {
  final int patrolsRun;
  final int incidentsLogged;
  final int alertsSentToClient;
  final Duration averageResponseTime;

  const WeeklySummary({
    required this.patrolsRun,
    required this.incidentsLogged,
    required this.alertsSentToClient,
    required this.averageResponseTime,
  });
}

enum LoadState { loading, loaded, error }

/// Talks to ApiClient and exposes the result as ChangeNotifier state.
/// Polls on a timer (simple and reliable) rather than a websocket, since
/// this app is checked a few times a day, not watched continuously —
/// nothing here needs push-latency freshness that polling can't give.
///
/// Falls back to the last-known-good data on a failed refresh rather
/// than clearing the screen, and surfaces [loadState]/[errorMessage]
/// so the UI can show an offline banner without losing what it already
/// had.
class ClientDataProvider extends ChangeNotifier {
  static const _pollInterval = Duration(minutes: 1);

  SiteStatus status = const SiteStatus(
    siteName: 'Loading…',
    patrolState: PatrolState.offline,
  );
  List<ClientAlert> alerts = [];
  WeeklySummary summary = const WeeklySummary(
    patrolsRun: 0,
    incidentsLogged: 0,
    alertsSentToClient: 0,
    averageResponseTime: Duration.zero,
  );

  LoadState loadState = LoadState.loading;
  String? errorMessage;

  Timer? _pollTimer;

  ClientDataProvider() {
    refresh();
    _pollTimer = Timer.periodic(_pollInterval, (_) => refresh());
  }

  Future<void> refresh() async {
    try {
      final results = await Future.wait([
        ApiClient.instance.fetchStatus(),
        ApiClient.instance.fetchAlerts(),
        ApiClient.instance.fetchSummary(),
      ]);
      status = results[0] as SiteStatus;
      alerts = results[1] as List<ClientAlert>;
      summary = results[2] as WeeklySummary;
      loadState = LoadState.loaded;
      errorMessage = null;
    } catch (e) {
      // Keep whatever data we already have — an offline banner is more
      // useful to a worried site owner than a blank screen.
      loadState = LoadState.error;
      errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> requestCheck() async {
    await ApiClient.instance.requestCheck();
    await refresh();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }
}
