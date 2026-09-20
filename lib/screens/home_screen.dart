import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/theme.dart';
import '../providers/drone_provider.dart';
import '../providers/mission_provider.dart';
import '../providers/detection_provider.dart';
import '../models/patrol_route.dart';
import '../models/detection_alert.dart';
import '../providers/gemini_provider.dart';
import '../providers/gcs_client_provider.dart';
import '../widgets/remote_alert_panel.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final gemini = context.watch<GeminiProvider>();

    return Scaffold(
      backgroundColor: SGTColors.navyDeep,
      body: Column(
        children: [
          _TopBar(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 900;

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 7,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              Expanded(child: _VideoFeed()),
                              const SizedBox(height: 12),
                              _TelemetryBar(),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: SGTColors.surface,
                            border: Border(
                              left: BorderSide(
                                color: SGTColors.border,
                                width: 1,
                              ),
                            ),
                          ),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _SectionHeader(
                                  index: '0.1',
                                  title: 'OPERATIONS',
                                  subtitle: 'LIVE PATROL CONTROLS',
                                ),
                                const SizedBox(height: 16),
                                _AlertPanel(),
                                const SizedBox(height: 16),
                                RemoteAlertPanel(),
                                const SizedBox(height: 16),
                                _GeminiPanel(gemini: gemini),
                                const SizedBox(height: 16),
                                _ActionButtons(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }

                return Column(
                  children: [
                    Expanded(flex: 5, child: _VideoFeed()),
                    _TelemetryBar(),
                    Expanded(
                      flex: 5,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _SectionHeader(
                              index: '0.1',
                              title: 'OPERATIONS',
                              subtitle: 'LIVE PATROL CONTROLS',
                            ),
                            const SizedBox(height: 14),
                            _AlertPanel(),
                            const SizedBox(height: 14),
                            RemoteAlertPanel(),
                            const SizedBox(height: 14),
                            _GeminiPanel(gemini: gemini),
                            const SizedBox(height: 14),
                            _ActionButtons(),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String index;
  final String title;
  final String subtitle;

  const _SectionHeader({
    required this.index,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: SGTColors.border, width: 1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            index,
            style: const TextStyle(
              fontFamily: 'Google Sans',
              fontSize: 10,
              fontWeight: FontWeight.w400,
              color: SGTColors.textMuted,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Google Sans',
                    fontSize: 11,
                    color: SGTColors.textPrimary,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: 'Google Sans',
                    fontSize: 9,
                    color: SGTColors.textMuted,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 5,
            height: 5,
            decoration: const BoxDecoration(
              color: SGTColors.textPrimary,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final drone = context.watch<DroneProvider>();
    final detection = context.watch<DetectionProvider>();
    final gcs = context.watch<GcsClientProvider>();

    return SafeArea(
      bottom: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: const BoxDecoration(
          color: SGTColors.navyDeep,
          border: Border(bottom: BorderSide(color: SGTColors.border, width: 1)),
        ),
        child: Row(
          children: [
            const Text(
              'SGT PATROL',
              style: TextStyle(
                fontFamily: 'Google Sans',
                color: SGTColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                letterSpacing: 1.8,
              ),
            ),
            const Spacer(),
            if (!drone.useMock)
              Text(
                'POS: ${gcs.latitude?.toStringAsFixed(4) ?? "NONE"}, ${gcs.longitude?.toStringAsFixed(4) ?? "NONE"}',
                style: const TextStyle(
                  fontFamily: 'Google Sans',
                  fontSize: 10,
                  color: SGTColors.textMuted,
                ),
              ),
            const SizedBox(width: 14),
            if (detection.hasCritical)
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: SGTColors.surfaceRaised,
                  border: Border.all(color: SGTColors.textPrimary, width: 1),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.crisis_alert, size: 11, color: SGTColors.danger),
                    const SizedBox(width: 5),
                    Text(
                      '${detection.criticalAlerts.length} CRITICAL',
                      style: const TextStyle(
                        fontFamily: 'Google Sans',
                        fontSize: 10,
                        color: SGTColors.danger,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              )
            else if (detection.unreadCount > 0)
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: SGTColors.surfaceRaised,
                  border: Border.all(color: SGTColors.textPrimary, width: 1),
                ),
                child: Text(
                  '${detection.unreadCount} ALERTS',
                  style: const TextStyle(
                    fontFamily: 'Google Sans',
                    fontSize: 10,
                    color: SGTColors.textPrimary,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: SGTColors.surfaceRaised,
                border: Border.all(
                  color: SGTColors.textPrimary,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: gcs.isConnected ? SGTColors.textPrimary : SGTColors.danger,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    gcs.isConnected ? 'ONLINE' : 'OFFLINE',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.0,
                      color: gcs.isConnected ? SGTColors.textPrimary : SGTColors.danger,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoFeed extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final drone = context.watch<DroneProvider>();
    final detection = context.watch<DetectionProvider>();
    final gcs = context.watch<GcsClientProvider>();

    return Container(
      decoration: BoxDecoration(
        color: SGTColors.surface,
        border: Border.all(color: SGTColors.border, width: 1),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (detection.currentFrameBase64 != null)
            Image.memory(
              base64Decode(detection.currentFrameBase64!),
              fit: BoxFit.cover,
              gaplessPlayback: true,
            )
          else
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'CAMERA FEED / OFFLINE',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      color: SGTColors.textMuted,
                      fontSize: 12,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    detection.isDetecting
                        ? 'Connecting to detection server...'
                        : 'Run detector.py then press START DETECT',
                    style: const TextStyle(
                      fontFamily: 'Google Sans',
                      color: SGTColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ..._cornerBrackets(),
          Positioned(
            bottom: 12,
            left: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: SGTColors.navyDeep.withOpacity(0.9),
                border: Border.all(color: SGTColors.border, width: 1),
              ),
              child: Text(
                (detection.isDetecting ? detection.statusMessage : drone.statusMessage).toUpperCase(),
                style: const TextStyle(
                  fontFamily: 'Google Sans',
                  color: SGTColors.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ),
          if (gcs.isConnected)
            Positioned(
              top: 12,
              left: 14,
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: SGTColors.danger,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'REC / LIVE',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      color: SGTColors.danger,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          Positioned(
            bottom: 12,
            right: 14,
            child: GestureDetector(
              onTap: () {
                if (detection.isDetecting) {
                  detection.disconnect();
                } else {
                  detection.connect();
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: SGTColors.surfaceRaised,
                  border: Border.all(
                    color: SGTColors.textPrimary,
                    width: 1,
                  ),
                ),
                child: Text(
                  detection.isDetecting ? 'STOP DETECT' : 'START DETECT',
                  style: TextStyle(
                    fontFamily: 'Google Sans',
                    fontSize: 10,
                    letterSpacing: 1.0,
                    fontWeight: FontWeight.w500,
                    color: detection.isDetecting ? SGTColors.danger : SGTColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _cornerBrackets() {
    const color = Color(0xFF3F3F46);
    const size = 12.0;
    const offset = 10.0;
    return [
      Positioned(top: offset, left: offset, child: _Bracket(size: size, color: color, top: true, left: true)),
      Positioned(top: offset, right: offset, child: _Bracket(size: size, color: color, top: true, left: false)),
      Positioned(bottom: offset, left: offset, child: _Bracket(size: size, color: color, top: false, left: true)),
      Positioned(bottom: offset, right: offset, child: _Bracket(size: size, color: color, top: false, left: false)),
    ];
  }
}

class _Bracket extends StatelessWidget {
  final double size;
  final Color color;
  final bool top, left;
  const _Bracket({required this.size, required this.color, required this.top, required this.left});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _BracketPainter(color, top, left)),
      );
}

class _BracketPainter extends CustomPainter {
  final Color color;
  final bool top, left;
  _BracketPainter(this.color, this.top, this.left);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    final path = Path();
    if (top && left) {
      path.moveTo(0, size.height); path.lineTo(0, 0); path.lineTo(size.width, 0);
    } else if (top && !left) {
      path.moveTo(0, 0); path.lineTo(size.width, 0); path.lineTo(size.width, size.height);
    } else if (!top && left) {
      path.moveTo(0, 0); path.lineTo(0, size.height); path.lineTo(size.width, size.height);
    } else {
      path.moveTo(0, size.height); path.lineTo(size.width, size.height); path.lineTo(size.width, 0);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_BracketPainter old) => false;
}

class _TelemetryBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final gcs = context.watch<GcsClientProvider>();
    final cells = [
      (label: 'ALTITUDE', value: gcs.relAltitude?.toStringAsFixed(1) ?? '0.0', unit: 'M'),
      (label: 'SPEED', value: gcs.groundspeed?.toStringAsFixed(1) ?? '0.0', unit: 'M/S'),
      (label: 'BATTERY', value: gcs.batteryPercent != null ? '${gcs.batteryPercent}' : '0', unit: '%'),
      (label: 'GPS SATS', value: gcs.satellites != null ? '${gcs.satellites}' : '0', unit: 'FIX'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: SGTColors.surface,
        border: Border.all(color: SGTColors.border, width: 1),
      ),
      child: Row(
        children: cells.map((cell) {
          final isBatLow = cell.label == 'BATTERY' && (gcs.batteryPercent ?? 100) <= 20;

          return Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: const BoxDecoration(
                border: Border(right: BorderSide(color: SGTColors.border, width: 1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        cell.label,
                        style: const TextStyle(
                          fontFamily: 'Google Sans',
                          fontSize: 9,
                          color: SGTColors.textMuted,
                          letterSpacing: 1.0,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      Text(
                        cell.unit,
                        style: const TextStyle(
                          fontFamily: 'Google Sans',
                          fontSize: 9,
                          color: SGTColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cell.value,
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 20,
                      fontWeight: FontWeight.w400,
                      color: isBatLow ? SGTColors.danger : SGTColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _AlertPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final detection = context.watch<DetectionProvider>();
    if (detection.activeAlerts.isEmpty) return const SizedBox.shrink();

    final critical = detection.activeAlerts.where((a) => a.isCritical).toList();
    final alertLevel = detection.activeAlerts.where((a) => a.isAlert).toList();
    final watch = detection.activeAlerts.where((a) => a.isWatch).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'ALERTS',
              style: TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 9,
                color: SGTColors.textMuted,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w500,
              ),
            ),
            GestureDetector(
              onTap: detection.clearAllAlerts,
              child: const Text(
                'CLEAR ALL',
                style: TextStyle(
                  fontFamily: 'Google Sans',
                  fontSize: 9,
                  color: SGTColors.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...critical.map((a) => _AlertCard(alert: a)),
        ...alertLevel.map((a) => _AlertCard(alert: a)),
        ...watch.map((a) => _AlertCard(alert: a)),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _AlertCard extends StatelessWidget {
  final DetectionAlert alert;
  const _AlertCard({required this.alert});

  @override
  Widget build(BuildContext context) {
    final detection = context.read<DetectionProvider>();
    final gcs = context.watch<GcsClientProvider>();
    final result = alert.engineResult;
    final isCritical = alert.isCritical;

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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  border: Border.all(color: SGTColors.textPrimary, width: 1),
                ),
                child: Text(
                  alert.levelLabel.toUpperCase(),
                  style: TextStyle(
                    fontFamily: 'Google Sans',
                    fontSize: 9,
                    color: isCritical ? SGTColors.danger : SGTColors.textPrimary,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  result.title,
                  style: const TextStyle(
                    fontFamily: 'Google Sans',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: SGTColors.textPrimary,
                  ),
                ),
              ),
              Text(
                alert.timeString,
                style: const TextStyle(
                  fontFamily: 'Google Sans',
                  fontSize: 10,
                  color: SGTColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            result.description,
            style: const TextStyle(fontFamily: 'Google Sans', fontSize: 11, color: SGTColors.textSecondary),
          ),
          if (alert.latitude != null) ...[
            const SizedBox(height: 4),
            Text(
              'GPS: ${alert.latitude!.toStringAsFixed(5)}, ${alert.longitude!.toStringAsFixed(5)}',
              style: const TextStyle(fontFamily: 'Google Sans', fontSize: 10, color: SGTColors.textMuted),
            ),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              result.actionLabel.toUpperCase(),
              style: TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 9,
                color: isCritical ? SGTColors.danger : SGTColors.textPrimary,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Row(
            children: [
              if (result.showCallAuthorities)
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      detection.markReportedToAuthorities(alert.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Authorities notified'),
                          backgroundColor: SGTColors.surfaceRaised,
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: SGTColors.surfaceRaised,
                        border: Border.all(color: SGTColors.textPrimary, width: 1),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.local_police_outlined, size: 12, color: SGTColors.danger),
                          SizedBox(width: 6),
                          Text(
                            'AUTHORITIES',
                            style: TextStyle(
                              fontFamily: 'Google Sans',
                              fontSize: 9,
                              color: SGTColors.danger,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (result.showCallAuthorities && result.showDispatchDrone)
                const SizedBox(width: 8),
              if (result.showDispatchDrone)
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      detection.markDroneDispatched(alert.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Drone dispatching to location')),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: SGTColors.surfaceRaised,
                        border: Border.all(color: SGTColors.textPrimary, width: 1),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.flight, size: 12, color: SGTColors.textPrimary),
                          SizedBox(width: 6),
                          Text(
                            'DISPATCH',
                            style: TextStyle(
                              fontFamily: 'Google Sans',
                              fontSize: 9,
                              color: SGTColors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (alert.isWatch) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () => detection.operatorEscalate(
                      alert.id,
                      lat: gcs.latitude,
                      lng: gcs.longitude,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: SGTColors.surfaceRaised,
                        border: Border.all(color: SGTColors.textPrimary, width: 1),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.arrow_upward, size: 12, color: SGTColors.textPrimary),
                          SizedBox(width: 6),
                          Text(
                            'ESCALATE',
                            style: TextStyle(
                              fontFamily: 'Google Sans',
                              fontSize: 9,
                              color: SGTColors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (result.isPatternCandidate) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      detection.verifyThreat(alert.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Verified as threat'),
                          backgroundColor: SGTColors.surfaceRaised,
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: SGTColors.surfaceRaised,
                        border: Border.all(color: SGTColors.textPrimary, width: 1),
                      ),
                      child: const Text(
                        'VERIFY THREAT',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Google Sans',
                          fontSize: 9,
                          fontWeight: FontWeight.w500,
                          color: SGTColors.danger,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: () => detection.notAConcern(alert.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: SGTColors.surfaceRaised,
                        border: Border.all(color: SGTColors.border, width: 1),
                      ),
                      child: const Text(
                        'DISMISS',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Google Sans',
                          fontSize: 9,
                          fontWeight: FontWeight.w400,
                          color: SGTColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ] else ...[
                GestureDetector(
                  onTap: () {
                    detection.confirmAlert(alert.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Confirmed')),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: SGTColors.surfaceRaised,
                      border: Border.all(color: SGTColors.textPrimary, width: 1),
                    ),
                    child: const Text(
                      'CONFIRM',
                      style: TextStyle(
                        fontFamily: 'Google Sans',
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                        color: SGTColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => detection.dismissAlert(alert.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: SGTColors.surfaceRaised,
                      border: Border.all(color: SGTColors.border, width: 1),
                    ),
                    child: const Text(
                      'DISMISS',
                      style: TextStyle(
                        fontFamily: 'Google Sans',
                        fontSize: 9,
                        fontWeight: FontWeight.w400,
                        color: SGTColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButtons extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final drone = context.watch<DroneProvider>();
    final gcs = context.watch<GcsClientProvider>();
    final mission = context.watch<MissionProvider>();
    final flightReady = drone.useMock ? drone.isConnected : gcs.isConnected;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _SGTButton(
                label: 'UPLOAD',
                icon: Icons.upload_outlined,
                enabled: flightReady && mission.canUpload,
                onTap: () => mission.uploadMission(
                  drone.useMock
                      ? PatrolRoute.defaultRoute
                      : PatrolRoute.relativeToPosition(
                          gcs.latitude ?? 0.0, gcs.longitude ?? 0.0),
                  useMock: drone.useMock,
                  gcs: gcs,
                  drone: drone,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SGTButton(
                label: 'PATROL',
                icon: Icons.play_arrow_outlined,
                enabled: flightReady && mission.canStart,
                onTap: () => mission.startMission(useMock: drone.useMock, gcs: gcs, drone: drone),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SGTButton(
                label: 'STOP',
                icon: Icons.stop_outlined,
                isDanger: true,
                enabled: flightReady && mission.canStop,
                onTap: () => mission.stopMission(useMock: drone.useMock, gcs: gcs, drone: drone),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _SGTButton(
                label: 'ARM MOTORS',
                icon: Icons.lock_open_outlined,
                enabled: flightReady,
                onTap: () => drone.useMock ? drone.arm() : gcs.arm(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SGTButton(
                label: 'TAKEOFF',
                icon: Icons.flight_takeoff_outlined,
                enabled: flightReady,
                onTap: () => drone.useMock
                    ? drone.takeoff(altitude: 10.0)
                    : gcs.takeoff(10.0),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _PanicButton(drone: drone),
      ],
    );
  }
}

class _SGTButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool enabled;
  final bool isDanger;
  final VoidCallback onTap;

  const _SGTButton({
    required this.label,
    required this.icon,
    required this.enabled,
    this.isDanger = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isDanger
        ? (enabled ? SGTColors.textPrimary : SGTColors.border)
        : (enabled ? SGTColors.textPrimary : SGTColors.border);

    final contentColor = isDanger
        ? (enabled ? SGTColors.danger : SGTColors.textMuted)
        : (enabled ? SGTColors.textPrimary : SGTColors.textMuted);

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: enabled ? SGTColors.surfaceRaised : SGTColors.surface,
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: contentColor),
            const SizedBox(height: 5),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 9,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w500,
                color: contentColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PanicButton extends StatelessWidget {
  final DroneProvider drone;
  const _PanicButton({required this.drone});

  @override
  Widget build(BuildContext context) {
    final detection = context.read<DetectionProvider>();
    final gcs = context.watch<GcsClientProvider>();

    return GestureDetector(
      onTap: gcs.isConnected
          ? () {
              final hasFix = gcs.latitude != null && gcs.longitude != null;
              detection.triggerPanic(
                lat: hasFix ? gcs.latitude : null,
                lng: hasFix ? gcs.longitude : null,
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(hasFix
                      ? 'Panic triggered. Drone dispatching to location'
                      : 'Panic triggered. Alert logged, no GPS fix yet'),
                  backgroundColor: SGTColors.surfaceRaised,
                ),
              );
            }
          : null,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: SGTColors.surfaceRaised,
          border: Border.all(
            color: SGTColors.textPrimary,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.crisis_alert,
              size: 14,
              color: gcs.isConnected ? SGTColors.danger : SGTColors.textMuted,
            ),
            const SizedBox(width: 8),
            Text(
              'OVERRIDE / PANIC DISPATCH',
              style: TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 10,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w500,
                color: gcs.isConnected ? SGTColors.danger : SGTColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
class _GeminiPanel extends StatelessWidget {
  final GeminiProvider gemini;
  const _GeminiPanel({required this.gemini});

  @override
  Widget build(BuildContext context) {
    final isDanger = gemini.sceneStatus.toUpperCase() == 'CONCERNING' ||
        gemini.riskLevel.toUpperCase() == 'HIGH';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SGTColors.surfaceRaised.withOpacity(0.65),
        border: Border.all(
          color: isDanger ? SGTColors.danger : SGTColors.textPrimary,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: gemini.isConnected ? SGTColors.textPrimary : SGTColors.danger,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'VISION TELEMETRY',
                style: TextStyle(
                  fontFamily: 'Google Sans',
                  color: SGTColors.textPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.0,
                ),
              ),
              const Spacer(),
              Text(
                gemini.isConnected ? 'SYNC' : 'LOST',
                style: TextStyle(
                  fontFamily: 'Google Sans',
                  color: gemini.isConnected ? SGTColors.textPrimary : SGTColors.danger,
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Scene & Risk Breakdown
          Row(
            children: [
              const Text(
                'SCENE',
                style: TextStyle(
                  fontFamily: 'Google Sans',
                  fontSize: 8,
                  color: SGTColors.textMuted,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              Text(
                gemini.sceneStatus.toUpperCase(),
                style: TextStyle(
                  fontFamily: 'Google Sans',
                  color: isDanger ? SGTColors.danger : SGTColors.textPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          Row(
            children: [
              const Text(
                'RISK LEVEL',
                style: TextStyle(
                  fontFamily: 'Google Sans',
                  fontSize: 8,
                  color: SGTColors.textMuted,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              Text(
                gemini.riskLevel.toUpperCase(),
                style: TextStyle(
                  fontFamily: 'Google Sans',
                  color: isDanger ? SGTColors.danger : SGTColors.textPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Entity Count Metrics
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _GeminiMetric(label: 'PEOPLE', value: '${gemini.peopleCount}'),
              _GeminiMetric(label: 'VEHICLES', value: '${gemini.vehicleCount}'),
              _GeminiMetric(label: 'CONFIDENCE', value: '${(gemini.confidence * 100).round()}%'),
            ],
          ),

          // Situational Interaction / Primary Concern
          if (gemini.interaction != 'NONE' || gemini.concern != 'NONE') ...[
            const SizedBox(height: 10),
            Text(
              (gemini.interaction != 'NONE' ? gemini.interaction : gemini.concern).toUpperCase(),
              style: TextStyle(
                fontFamily: 'Google Sans',
                color: isDanger ? SGTColors.danger : SGTColors.textPrimary,
                fontSize: 9,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.6,
              ),
            ),
          ],

          // Situational Narrative Summary
          if (gemini.summary.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              gemini.summary,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Google Sans',
                color: SGTColors.textSecondary,
                fontSize: 10,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}



class _GeminiMetric extends StatelessWidget {
  final String label;
  final String value;
  const _GeminiMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Google Sans',
            color: SGTColors.textMuted,
            fontSize: 8,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Google Sans',
            color: SGTColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}