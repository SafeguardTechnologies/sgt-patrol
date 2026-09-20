import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import 'models.dart';

// ---------------------------------------------------------------------------
// Shared Tactical Wireframe Tokens
// ---------------------------------------------------------------------------

class SectionCard extends StatelessWidget {
  final Widget child;
  final Color? borderColor;
  const SectionCard({super.key, required this.child, this.borderColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF121214),
        border: Border.all(
          color: borderColor ?? const Color(0xFF27272A),
          width: 1,
        ),
      ),
      child: child,
    );
  }
}

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<ClientDataProvider>();
    if (data.loadState != LoadState.error) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF121214),
        border: Border.all(color: Colors.white, width: 1),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 16, color: Color(0xFFEF4444)),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Showing last update received: unable to refresh.',
              style: TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 11,
                color: Color(0xFFEF4444),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => context.read<ClientDataProvider>().refresh(),
            child: const Text(
              'RETRY',
              style: TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 10,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.8,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes}m ago';
  if (d.inHours < 24) return '${d.inHours}h ago';
  return '${d.inDays}d ago';
}

class DroneMarkerIcon extends StatelessWidget {
  final PatrolState state;
  const DroneMarkerIcon({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final isOffline = state == PatrolState.offline;
    final color = isOffline ? const Color(0xFFEF4444) : Colors.white;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF000000).withOpacity(0.85),
        border: Border.all(color: color, width: 1),
      ),
      child: Icon(Icons.flight, color: color, size: 16),
    );
  }
}

// ---------------------------------------------------------------------------
// Home Screen
// ---------------------------------------------------------------------------

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<ClientDataProvider>();
    final s = data.status;
    final allClear = data.alerts.every((a) => a.resolved);
    final loading = data.loadState == LoadState.loading;

    return SafeArea(
      child: RefreshIndicator(
        color: Colors.white,
        backgroundColor: const Color(0xFF121214),
        onRefresh: () => context.read<ClientDataProvider>().refresh(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const OfflineBanner(),
            Text(
              s.siteName.toUpperCase(),
              style: const TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                letterSpacing: 1.2,
                color: Color(0xFF71717A),
              ),
            ),
            const SizedBox(height: 12),

            if (loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.white),
                ),
              )
            else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                decoration: BoxDecoration(
                  color: const Color(0xFF121214),
                  border: Border.all(
                    color: Colors.white,
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      allClear ? Icons.shield_outlined : Icons.warning_amber_rounded,
                      size: 32,
                      color: allClear ? Colors.white : const Color(0xFFEF4444),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      allClear ? 'ALL CLEAR' : 'ACTIVE ALERT',
                      style: TextStyle(
                        fontFamily: 'Google Sans',
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 1.0,
                        color: allClear ? Colors.white : const Color(0xFFEF4444),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _patrolStateLabel(s.patrolState).toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'Google Sans',
                        fontSize: 10,
                        letterSpacing: 0.6,
                        color: Color(0xFFA1A1AA),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              SectionCard(
                child: Row(
                  children: [
                    Expanded(
                      child: _InfoLine(
                        label: 'LAST PATROL',
                        value: s.lastPatrolCompleted != null
                            ? _timeAgo(s.lastPatrolCompleted!)
                            : 'NONE',
                      ),
                    ),
                    Container(width: 1, height: 32, color: const Color(0xFF27272A)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _InfoLine(
                        label: 'NEXT PATROL',
                        value: s.nextPatrol != null
                            ? DateFormat.jm().format(s.nextPatrol!)
                            : 'NONE',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              SectionCard(
                child: SizedBox(
                  height: 200,
                  child: (s.droneLat != null && s.droneLng != null)
                      ? FlutterMap(
                          options: MapOptions(
                            initialCenter: LatLng(s.droneLat!, s.droneLng!),
                            initialZoom: 15,
                            interactionOptions: const InteractionOptions(
                              flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                            ),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.sgt.client',
                            ),
                            MarkerLayer(markers: [
                              Marker(
                                point: LatLng(s.droneLat!, s.droneLng!),
                                width: 28,
                                height: 28,
                                child: DroneMarkerIcon(state: s.patrolState),
                              ),
                            ]),
                          ],
                        )
                      : const Center(
                          child: Text(
                            'NO POSITION DATA',
                            style: TextStyle(
                              fontFamily: 'Google Sans',
                              fontSize: 10,
                              color: Color(0xFF71717A),
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 14),

              GestureDetector(
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await context.read<ClientDataProvider>().requestCheck();
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Check requested: drone dispatching'),
                        backgroundColor: Color(0xFF121214),
                      ),
                    );
                  } catch (e) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text('Could not send request: $e'),
                        backgroundColor: const Color(0xFF121214),
                      ),
                    );
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    color: const Color(0xFF121214),
                    border: Border.all(color: Colors.white, width: 1),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_active_outlined, size: 16, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        'REQUEST A CHECK NOW',
                        style: TextStyle(
                          fontFamily: 'Google Sans',
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 1.0,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _patrolStateLabel(PatrolState s) {
    switch (s) {
      case PatrolState.onSite:
        return 'Drone on site';
      case PatrolState.patrolling:
        return 'Patrol in progress';
      case PatrolState.standby:
        return 'On standby';
      case PatrolState.offline:
        return 'Currently offline';
    }
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;
  const _InfoLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 8,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.8,
            color: Color(0xFF71717A),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value.toUpperCase(),
          style: const TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Alerts Screen
// ---------------------------------------------------------------------------

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<ClientDataProvider>();
    final alerts = data.alerts;

    return SafeArea(
      child: RefreshIndicator(
        color: Colors.white,
        backgroundColor: const Color(0xFF121214),
        onRefresh: () => context.read<ClientDataProvider>().refresh(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const OfflineBanner(),
            if (data.loadState == LoadState.loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.white),
                ),
              )
            else if (alerts.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    'NO ALERTS LOGGED',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 10,
                      color: Color(0xFF71717A),
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              )
            else
              ...alerts.map((a) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SectionCard(
                      borderColor: a.resolved ? const Color(0xFF27272A) : Colors.white,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            a.resolved ? Icons.check_circle_outline : Icons.error_outline,
                            size: 16,
                            color: a.resolved ? Colors.white : const Color(0xFFEF4444),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  a.title,
                                  style: TextStyle(
                                    fontFamily: 'Google Sans',
                                    fontWeight: FontWeight.w500,
                                    fontSize: 12,
                                    color: a.resolved ? Colors.white : const Color(0xFFEF4444),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  a.action,
                                  style: const TextStyle(
                                    fontFamily: 'Google Sans',
                                    fontSize: 11,
                                    color: Color(0xFFA1A1AA),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _timeAgo(a.time).toUpperCase(),
                                  style: const TextStyle(
                                    fontFamily: 'Google Sans',
                                    fontSize: 9,
                                    color: Color(0xFF71717A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Reports Screen (Aggregate Analytics & Audit Summary)
// ---------------------------------------------------------------------------

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<ClientDataProvider>();
    final summary = data.summary;
    final alerts = data.alerts;

    final resolvedCount = alerts.where((a) => a.resolved).length;
    final pendingCount = alerts.length - resolvedCount;
    final resolutionRate = alerts.isNotEmpty
        ? ((resolvedCount / alerts.length) * 100).toStringAsFixed(0)
        : '100';

    return SafeArea(
      child: RefreshIndicator(
        color: Colors.white,
        backgroundColor: const Color(0xFF121214),
        onRefresh: () => context.read<ClientDataProvider>().refresh(),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 720;

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const OfflineBanner(),

                      // Header
                      Row(
                        children: [
                          Container(width: 24, height: 1, color: Colors.white),
                          const SizedBox(width: 10),
                          const Text(
                            'WEEKLY REPORT & COMPLIANCE AUDIT',
                            style: TextStyle(
                              fontFamily: 'Google Sans',
                              fontSize: 9,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 1.5,
                              color: Color(0xFF71717A),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Metric Summary Cards
                      GridView.count(
                        crossAxisCount: isWide ? 4 : 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: isWide ? 1.6 : 1.7,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          _StatTile(
                            label: 'PATROLS EXECUTED',
                            value: '${summary.patrolsRun}',
                            icon: Icons.flight_outlined,
                          ),
                          _StatTile(
                            label: 'INCIDENTS LOGGED',
                            value: '${summary.incidentsLogged}',
                            icon: Icons.shield_outlined,
                          ),
                          _StatTile(
                            label: 'CLIENT ALERTS',
                            value: '${summary.alertsSentToClient}',
                            icon: Icons.notifications_active_outlined,
                          ),
                          _StatTile(
                            label: 'AVG DISPATCH TIME',
                            value: '${summary.averageResponseTime.inMinutes}M '
                                '${summary.averageResponseTime.inSeconds % 60}S',
                            icon: Icons.timer_outlined,
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Operational SLA & Dispatch Performance
                      SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.verified_outlined, size: 14, color: Colors.white),
                                SizedBox(width: 8),
                                Text(
                                  'OPERATIONAL SLA & RESOLUTION EFFICIENCY',
                                  style: TextStyle(
                                    fontFamily: 'Google Sans',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 1.0,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: _MetricSubRow(
                                    label: 'CLEARANCE RATE',
                                    value: '$resolutionRate%',
                                    highlightColor: Colors.white,
                                  ),
                                ),
                                Container(width: 1, height: 28, color: const Color(0xFF27272A)),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: _MetricSubRow(
                                    label: 'DISMISSED / VERIFIED',
                                    value: '$resolvedCount',
                                    highlightColor: Colors.white,
                                  ),
                                ),
                                Container(width: 1, height: 28, color: const Color(0xFF27272A)),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: _MetricSubRow(
                                    label: 'PENDING ESCALATIONS',
                                    value: '$pendingCount',
                                    highlightColor: pendingCount > 0 ? const Color(0xFFEF4444) : Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Incident Categorization Breakdown
                      SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'DETECTION CLASSIFICATION MIX',
                              style: TextStyle(
                                fontFamily: 'Google Sans',
                                fontSize: 9,
                                letterSpacing: 1.0,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF71717A),
                              ),
                            ),
                            const SizedBox(height: 14),
                            _ClassificationBar(
                              label: 'PERIMETER TRESPASS & HUMAN LOITERING',
                              count: alerts.where((a) => a.title.toLowerCase().contains('person') || a.title.toLowerCase().contains('presence')).length,
                              total: alerts.isEmpty ? 1 : alerts.length,
                            ),
                            const SizedBox(height: 12),
                            _ClassificationBar(
                              label: 'RESTRICTED VEHICULAR MOVEMENTS',
                              count: alerts.where((a) => a.title.toLowerCase().contains('vehicle')).length,
                              total: alerts.isEmpty ? 1 : alerts.length,
                            ),
                            const SizedBox(height: 12),
                            _ClassificationBar(
                              label: 'AUTOMATED PATROL RECONNAISSANCE',
                              count: summary.patrolsRun,
                              total: (summary.patrolsRun + alerts.length) == 0 ? 1 : (summary.patrolsRun + alerts.length),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF121214),
        border: Border.all(color: const Color(0xFF27272A), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Google Sans',
                  fontSize: 8,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFFA1A1AA),
                ),
              ),
              Icon(icon, size: 14, color: const Color(0xFFA1A1AA)),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Google Sans',
              fontSize: 18,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricSubRow extends StatelessWidget {
  final String label;
  final String value;
  final Color highlightColor;

  const _MetricSubRow({
    required this.label,
    required this.value,
    required this.highlightColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 8,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w500,
            color: Color(0xFF71717A),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: highlightColor,
          ),
        ),
      ],
    );
  }
}

class _ClassificationBar extends StatelessWidget {
  final String label;
  final int count;
  final int total;

  const _ClassificationBar({
    required this.label,
    required this.count,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final pct = total > 0 ? (count / total).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 9,
                color: Color(0xFFA1A1AA),
              ),
            ),
            Text(
              '$count',
              style: const TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          height: 4,
          color: const Color(0xFF27272A),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: pct,
            child: Container(color: Colors.white),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Settings Screen
// ---------------------------------------------------------------------------

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ClientDataProvider>().status;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SITE IDENTIFIER',
                  style: TextStyle(
                    fontFamily: 'Google Sans',
                    fontSize: 8,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF71717A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.siteName.toUpperCase(),
                  style: const TextStyle(
                    fontFamily: 'Google Sans',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'ESCALATION CONTACT',
                  style: TextStyle(
                    fontFamily: 'Google Sans',
                    fontSize: 8,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF71717A),
                  ),
                ),
                SizedBox(height: 10),
                _SettingsRow(icon: Icons.person_outline, label: 'PRIMARY CONTACT', value: 'NOT SET'),
                SizedBox(height: 8),
                _SettingsRow(icon: Icons.phone_outlined, label: 'PHONE', value: 'NOT SET'),
                SizedBox(height: 8),
                _SettingsRow(icon: Icons.email_outlined, label: 'EMAIL', value: 'NOT SET'),
              ],
            ),
          ),
          const SizedBox(height: 10),

          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'NOTIFICATIONS',
                  style: TextStyle(
                    fontFamily: 'Google Sans',
                    fontSize: 8,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF71717A),
                  ),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: Colors.white,
                  title: const Text(
                    'PUSH ALERTS',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                  subtitle: const Text(
                    'Instant notifications upon flagged activity',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 10,
                      color: Color(0xFFA1A1AA),
                    ),
                  ),
                  value: true,
                  onChanged: (_) {},
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: Colors.white,
                  title: const Text(
                    'WEEKLY REPORT',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                  subtitle: const Text(
                    'Activity briefing every Monday',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 10,
                      color: Color(0xFFA1A1AA),
                    ),
                  ),
                  value: true,
                  onChanged: (_) {},
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'DEPLOYMENT PLAN',
                  style: TextStyle(
                    fontFamily: 'Google Sans',
                    fontSize: 8,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF71717A),
                  ),
                ),
                SizedBox(height: 10),
                _SettingsRow(icon: Icons.workspace_premium_outlined, label: 'TIER', value: 'PILOT DEPLOYMENT'),
                SizedBox(height: 8),
                _SettingsRow(icon: Icons.receipt_long_outlined, label: 'BILLING', value: 'UNCONFIGURED'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SettingsRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: const Color(0xFF71717A)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Google Sans',
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: Color(0xFFA1A1AA),
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 10,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}