import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/theme.dart';
import '../providers/gcs_client_provider.dart';
import '../providers/mission_provider.dart';

/// RemoteAlertPanel — panic alerts from gcs_web.py (a remote phone
/// button, relayed through the VM at PANIC_URL), with live dispatch
/// status and an ABORT for an active dispatch.
///
/// AUTO-DISPATCH: incoming alerts launch the aircraft automatically
/// (GcsClientProvider._maybeAutoDispatch, fired from the alert poll), so
/// the per-alert DISPATCH button here is a manual fallback for when auto
/// was skipped or rejected — usually a closed safety gate or a local
/// mission that had to clear first. autoDispatchError says which.
///
/// MUTUAL EXCLUSION: a gcs_web.py dispatch and a MissionProvider patrol
/// command the same vehicle over independent MAVLink paths, with nothing
/// on the flight controller arbitrating between them. The manual button
/// below is disabled while a local mission runs; auto-dispatch instead
/// stands the local mission down (main.dart's onAutoDispatch hook),
/// since a panic outranks a patrol. Both are software-only guards — same
/// caveat as gcs_web.py's own gate(): neither stops someone using
/// gcs_web.py's built-in web UI at the same time.
class RemoteAlertPanel extends StatelessWidget {
  const RemoteAlertPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final gcs = context.watch<GcsClientProvider>();
    final mission = context.watch<MissionProvider>();

    final localMissionActive = mission.state == MissionState.executing ||
        mission.state == MissionState.holding;

    if (gcs.alerts.isEmpty &&
        gcs.alertsError == null &&
        !gcs.missionActive) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'REMOTE ALERTS',
              style: TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 9,
                color: SGTColors.textMuted,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: gcs.isConnected ? SGTColors.textPrimary : SGTColors.danger,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        if (gcs.alertsError != null) _RemoteAlertError(message: gcs.alertsError!),

        if (gcs.autoDispatchError != null)
          _RemoteAlertError(
            message: gcs.autoDispatchError!,
            prefix: null, // already a full sentence from the provider
            icon: Icons.flight_takeoff,
          ),

        if (gcs.missionActive) _RemoteMissionStatus(gcs: gcs),

        if (localMissionActive && gcs.alerts.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Local mission active: remote dispatch disabled until cleared.',
              style: TextStyle(fontFamily: 'Google Sans', fontSize: 10, color: SGTColors.danger),
            ),
          ),

        ...gcs.alerts.map((a) => _RemoteAlertCard(
              alert: a,
              disabled: !gcs.isGateOpen || gcs.missionActive || localMissionActive,
              disabledReason: !gcs.isGateOpen
                  ? gcs.gateReason
                  : (gcs.missionActive
                      ? 'remote dispatch already active'
                      : (localMissionActive
                          ? 'local mission active'
                          : null)),
            )),

        const SizedBox(height: 4),
      ],
    );
  }
}

class _RemoteAlertError extends StatelessWidget {
  final String message;
  final String? prefix;
  final IconData icon;
  const _RemoteAlertError({
    required this.message,
    this.prefix = 'REMOTE FEED ERROR',
    this.icon = Icons.wifi_off,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: SGTColors.dangerBg,
        border: Border.all(color: SGTColors.danger, width: 1),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: SGTColors.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              prefix == null
                  ? message.toUpperCase()
                  : '$prefix: ${message.toUpperCase()}',
              style: const TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 10,
                color: SGTColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RemoteMissionStatus extends StatelessWidget {
  final GcsClientProvider gcs;
  const _RemoteMissionStatus({required this.gcs});

  @override
  Widget build(BuildContext context) {
    final dist = gcs.missionDistance;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SGTColors.surfaceRaised,
        border: Border.all(color: SGTColors.textPrimary, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.flight, size: 14, color: SGTColors.textPrimary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'DISPATCH: ${gcs.missionPhase.toUpperCase()}'
                  '${dist != null ? ' / ${dist.toStringAsFixed(0)}M REMAINING' : ''}',
                  style: const TextStyle(
                    fontFamily: 'Google Sans',
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.6,
                    color: SGTColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () async {
              final err = await gcs.abort();
              if (context.mounted && err != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Abort failed: $err'),
                    backgroundColor: SGTColors.danger,
                  ),
                );
              }
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                color: SGTColors.dangerBg,
                border: Border.all(color: SGTColors.danger, width: 1),
              ),
              child: const Text(
                'ABORT DISPATCH',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Google Sans',
                  fontSize: 10,
                  letterSpacing: 1.0,
                  fontWeight: FontWeight.w500,
                  color: SGTColors.danger,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RemoteAlertCard extends StatelessWidget {
  final PanicAlert alert;
  final bool disabled;
  final String? disabledReason;

  const _RemoteAlertCard({
    required this.alert,
    required this.disabled,
    this.disabledReason,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SGTColors.dangerBg,
        border: Border.all(color: SGTColors.danger, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  border: Border.all(color: SGTColors.danger, width: 1),
                ),
                child: const Text(
                  'PANIC',
                  style: TextStyle(
                    fontFamily: 'Google Sans',
                    fontSize: 9,
                    color: SGTColors.danger,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${alert.lat.toStringAsFixed(5)}, ${alert.lon.toStringAsFixed(5)}',
                  style: const TextStyle(
                    fontFamily: 'Google Sans',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: SGTColors.danger,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'ACCURACY: ${alert.accuracyM.toStringAsFixed(0)}M / ID: ${alert.id}',
            style: const TextStyle(
              fontFamily: 'Google Sans',
              fontSize: 9,
              color: SGTColors.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: disabled ? null : () => _dispatch(context),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                color: disabled ? SGTColors.surface : SGTColors.surfaceRaised,
                border: Border.all(
                  color: disabled ? SGTColors.border : SGTColors.textPrimary,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.flight,
                    size: 13,
                    color: disabled ? SGTColors.textMuted : SGTColors.textPrimary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    disabled
                        ? 'DISPATCH / ${disabledReason?.toUpperCase() ?? 'UNAVAILABLE'}'
                        : 'DISPATCH INTERCEPT',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 9,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w500,
                      color: disabled ? SGTColors.textMuted : SGTColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _dispatch(BuildContext context) async {
    // No confirmation: alerts auto-dispatch on arrival, so this manual
    // path is the fallback used when auto-dispatch was skipped or
    // rejected (closed gate, local mission, transient failure).
    // Requiring a confirm here would make the fallback slower than the
    // automatic path it backs up.
    final gcs = context.read<GcsClientProvider>();
    final err = await gcs.dispatch(lat: alert.lat, lon: alert.lon, id: alert.id);

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Dispatching to target...'),
        backgroundColor: err != null ? SGTColors.danger : SGTColors.surfaceRaised,
      ),
    );
  }
}