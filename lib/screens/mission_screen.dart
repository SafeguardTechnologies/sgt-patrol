import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../theme/theme.dart';
import '../providers/drone_provider.dart';
import '../providers/mission_provider.dart';
import '../providers/route_provider.dart';
import '../providers/gcs_client_provider.dart';
import '../models/patrol_route.dart';

class MissionScreen extends StatefulWidget {
  const MissionScreen({super.key});

  @override
  State<MissionScreen> createState() => _MissionScreenState();
}

class _MissionScreenState extends State<MissionScreen> {
  final MapController _mapController = MapController();

  final List<PatrolWaypoint> _customWaypoints = [];
  bool _drawingMode = false;
  double _waypointAltitude = 20.0;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) {
    if (!_drawingMode) return;
    setState(() {
      _customWaypoints.add(PatrolWaypoint(
        latitude: point.latitude,
        longitude: point.longitude,
        altitude: _waypointAltitude,
      ));
    });
  }

  void _removeWaypoint(int index) {
    setState(() {
      _customWaypoints.removeAt(index);
    });
  }

  void _clearWaypoints() {
    setState(() {
      _customWaypoints.clear();
    });
  }

  PatrolRoute get _activeRoute {
    if (_customWaypoints.isNotEmpty) {
      return PatrolRoute(
        name: 'Custom patrol route',
        waypoints: _customWaypoints,
      );
    }
    final drone = context.read<DroneProvider>();
    return drone.useMock
        ? PatrolRoute.defaultRoute
        : PatrolRoute.relativeToPosition(drone.latitude, drone.longitude);
  }

  Future<void> _saveCurrentRoute() async {
    if (_customWaypoints.isEmpty) return;
    final nameController = TextEditingController();

    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SGTColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: SGTColors.border, width: 1),
        ),
        title: const Text(
          'SAVE PATROL ROUTE',
          style: TextStyle(
            fontFamily: 'Google Sans',
            color: SGTColors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.2,
          ),
        ),
        content: TextField(
          controller: nameController,
          autofocus: true,
          style: const TextStyle(fontFamily: 'Google Sans', color: SGTColors.textPrimary, fontSize: 12),
          decoration: const InputDecoration(
            hintText: 'e.g. North perimeter grid',
            hintStyle: TextStyle(fontFamily: 'Google Sans', color: SGTColors.textMuted, fontSize: 11),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: SGTColors.border),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: SGTColors.textPrimary),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL', style: TextStyle(fontFamily: 'Google Sans', color: SGTColors.textMuted, fontSize: 10)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, nameController.text.trim()),
            child: const Text('SAVE', style: TextStyle(fontFamily: 'Google Sans', color: SGTColors.textPrimary, fontSize: 10, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );

    if (name == null || name.isEmpty) return;
    if (!mounted) return;

    await context.read<RouteProvider>().saveRoute(name, _customWaypoints);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved "$name"')),
      );
    }
  }

  void _showSavedRoutesSheet() {
    final routeProvider = context.read<RouteProvider>();

    showModalBottomSheet(
      context: context,
      backgroundColor: SGTColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: SGTColors.border, width: 1),
      ),
      builder: (ctx) {
        return Consumer<RouteProvider>(
          builder: (ctx, provider, _) {
            final routes = provider.savedRoutes;
            if (routes.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No saved routes found.',
                  style: TextStyle(fontFamily: 'Google Sans', color: SGTColors.textMuted, fontSize: 11),
                ),
              );
            }
            return ListView(
              shrinkWrap: true,
              children: routes.map((r) {
                return ListTile(
                  title: Text(
                    r.name.toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'Google Sans',
                      color: SGTColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.8,
                    ),
                  ),
                  subtitle: Text(
                    '${r.waypoints.length} WAYPOINTS ASSIGNED',
                    style: const TextStyle(
                      fontFamily: 'Google Sans',
                      color: SGTColors.textMuted,
                      fontSize: 9,
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: SGTColors.danger, size: 18),
                    onPressed: () => routeProvider.deleteRoute(r.id),
                  ),
                  onTap: () {
                    setState(() {
                      _customWaypoints
                        ..clear()
                        ..addAll(r.waypoints);
                    });
                    Navigator.pop(ctx);
                  },
                );
              }).toList(),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final drone = context.watch<DroneProvider>();
    final mission = context.watch<MissionProvider>();
    final gcs = context.watch<GcsClientProvider>();

    final centerLat = gcs.latitude ?? -33.919;
    final centerLng = gcs.longitude ?? 18.423;
    final route = _activeRoute;

    return Scaffold(
      backgroundColor: SGTColors.navyDeep,
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            const Text(
              'MISSION PLANNER',
              style: TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: SGTColors.surfaceRaised,
                
                border: Border.all(
                  color: SGTColors.textPrimary,
                 
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: gcs.isConnected ? SGTColors.textPrimary : SGTColors.danger,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    gcs.isConnected ? 'ONLINE' : 'DISCONNECTED',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 9,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w500,
                      color: gcs.isConnected ? SGTColors.textPrimary : SGTColors.danger,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          _MissionToolbarButton(
            icon: _drawingMode ? Icons.edit_location : Icons.edit_location_outlined,
            label: _drawingMode ? 'DRAWING' : 'DRAW ROUTE',
            active: _drawingMode,
            onTap: () => setState(() => _drawingMode = !_drawingMode),
          ),
          if (_customWaypoints.isNotEmpty)
            _MissionToolbarButton(
              icon: Icons.save_outlined,
              label: 'SAVE',
              onTap: _saveCurrentRoute,
            ),
          _MissionToolbarButton(
            icon: Icons.folder_open_outlined,
            label: 'LOAD',
            onTap: _showSavedRoutesSheet,
          ),
          _MissionToolbarButton(
            icon: Icons.my_location_outlined,
            label: 'TEST HOLD',
            onTap: () {
              final d = context.read<DroneProvider>();
              if (gcs.latitude == null) return;
              d.reposition(
                lat: gcs.latitude! + 0.0005,
                lng: d.longitude,
                alt: 20,
              );
            },
          ),
          if (_customWaypoints.isNotEmpty)
            _MissionToolbarButton(
              icon: Icons.delete_outline,
              label: 'CLEAR',
              danger: true,
              onTap: _clearWaypoints,
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          if (_drawingMode)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: const BoxDecoration(
                color: SGTColors.surfaceRaised,
                border: Border(bottom: BorderSide(color: SGTColors.border, width: 1)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.touch_app_outlined, size: 14, color: SGTColors.textPrimary),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'DRAW MODE ACTIVE: TAP MAP TO ADD WAYPOINTS, TAP MARKER TO REMOVE',
                      style: TextStyle(
                        fontFamily: 'Google Sans',
                        fontSize: 9,
                        color: SGTColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const Text(
                    'TARGET ALT:',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 9,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w500,
                      color: SGTColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => setState(
                      () => _waypointAltitude = (_waypointAltitude - 5).clamp(5, 120),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(border: Border.all(color: SGTColors.border)),
                      child: const Text('-', style: TextStyle(color: SGTColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w500)),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      '${_waypointAltitude.toInt()}M',
                      style: const TextStyle(
                        fontFamily: 'Google Sans',
                        fontSize: 11,
                        color: SGTColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(
                      () => _waypointAltitude = (_waypointAltitude + 5).clamp(5, 120),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(border: Border.all(color: SGTColors.border)),
                      child: const Text('+', style: TextStyle(color: SGTColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w500)),
                    ),
                  ),
                ],
              ),
            ),

          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: LatLng(centerLat, centerLng),
                    initialZoom: 16,
                    onTap: _onMapTap,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.sgt.patrol',
                    ),
                    if (route.waypoints.length >= 3)
                      PolygonLayer(
                        polygons: [
                          Polygon(
                            points: route.waypoints
                                .map((w) => LatLng(w.latitude, w.longitude))
                                .toList(),
                            color: Colors.white.withOpacity(0.04),
                            borderColor: SGTColors.textPrimary,
                            borderStrokeWidth: 1.5,
                          ),
                        ],
                      ),
                    if (route.waypoints.length >= 2)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: <LatLng>[
                              ...route.waypoints.map((w) => LatLng(w.latitude, w.longitude)),
                              if (route.waypoints.length >= 3)
                                LatLng(
                                  route.waypoints.first.latitude,
                                  route.waypoints.first.longitude,
                                ),
                            ],
                            color: SGTColors.textPrimary,
                            strokeWidth: 1.5,
                          ),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        ...route.waypoints.asMap().entries.map((e) {
                          final isCurrent =
                              mission.state == MissionState.executing &&
                              mission.currentWaypoint == e.key + 1;
                          final isCustom = _customWaypoints.isNotEmpty;

                          return Marker(
                            point: LatLng(e.value.latitude, e.value.longitude),
                            width: 24,
                            height: 24,
                            child: GestureDetector(
                              onTap: isCustom ? () => _removeWaypoint(e.key) : null,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isCurrent ? SGTColors.textPrimary : SGTColors.surface,
                                  border: Border.all(
                                    color: isCurrent ? SGTColors.danger : SGTColors.borderLight,
                                    width: 1,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    '${e.key + 1}',
                                    style: TextStyle(
                                      fontFamily: 'Google Sans',
                                      fontSize: 10,
                                      color: isCurrent ? SGTColors.navyDeep : SGTColors.textPrimary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                        if (gcs.latitude != null && gcs.longitude != null)
                          Marker(
                            point: LatLng(gcs.latitude!, gcs.longitude!),
                            width: 30,
                            height: 30,
                            child: Container(
                              decoration: BoxDecoration(
                                color: SGTColors.navyDeep.withOpacity(0.8),
                                border: Border.all(color: SGTColors.textPrimary, width: 1),
                              ),
                              child: const Icon(
                                Icons.flight,
                                color: SGTColors.textPrimary,
                                size: 16,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),

                Positioned(
                  top: 16,
                  right: 16,
                  child: _MapStatusCard(
                    drone: drone,
                    mission: mission,
                  ),
                ),

                if (gcs.isConnected)
                  Positioned(
                    bottom: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: SGTColors.surface.withOpacity(0.95),
                        border: Border.all(color: SGTColors.border, width: 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'LIVE POSITION',
                            style: TextStyle(
                              fontFamily: 'Google Sans',
                              fontSize: 8,
                              letterSpacing: 1.0,
                              color: SGTColors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${gcs.latitude?.toStringAsFixed(5) ?? "NONE"}, ${gcs.longitude?.toStringAsFixed(5) ?? "NONE"}',
                            style: const TextStyle(
                              fontFamily: 'Google Sans',
                              fontSize: 10,
                              color: SGTColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'ALT ${gcs.relAltitude?.toStringAsFixed(1) ?? "0.0"} M',
                            style: const TextStyle(
                              fontFamily: 'Google Sans',
                              fontSize: 9,
                              color: SGTColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          _MissionControls(activeRoute: route),
        ],
      ),
    );
  }
}

class _MissionToolbarButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool danger;

  const _MissionToolbarButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = danger
        ? SGTColors.danger
        : (active ? SGTColors.textPrimary : SGTColors.textSecondary);

    final background = danger
        ? SGTColors.dangerBg
        : (active ? SGTColors.surfaceRaised : SGTColors.surface);

    final border = danger
        ? SGTColors.danger
        : (active ? SGTColors.textPrimary : SGTColors.border);

    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: background,
            border: Border.all(color: border, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: foreground),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Google Sans',
                  fontSize: 9,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w500,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapStatusCard extends StatelessWidget {
  final DroneProvider drone;
  final MissionProvider mission;

  const _MapStatusCard({
    required this.drone,
    required this.mission,
  });

  @override
  Widget build(BuildContext context) {
    final executing = mission.state == MissionState.executing;
    final isAlert = mission.state == MissionState.error || mission.state == MissionState.holding;

    return Container(
      width: 200,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SGTColors.surface.withOpacity(0.95),
        border: Border.all(color: isAlert ? SGTColors.danger : SGTColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'PATROL STATUS',
                style: TextStyle(
                  fontFamily: 'Google Sans',
                  fontSize: 9,
                  color: SGTColors.textMuted,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.0,
                ),
              ),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: isAlert ? SGTColors.danger : (executing ? SGTColors.textPrimary : SGTColors.textMuted),
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text(
                'STATE',
                style: TextStyle(fontFamily: 'Google Sans', fontSize: 8, letterSpacing: 0.8, color: SGTColors.textMuted),
              ),
              const Spacer(),
              Text(
                executing ? 'EXECUTING' : mission.state.name.toUpperCase(),
                style: TextStyle(
                  fontFamily: 'Google Sans',
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  color: isAlert ? SGTColors.danger : SGTColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Text(
                'WAYPOINT',
                style: TextStyle(fontFamily: 'Google Sans', fontSize: 8, letterSpacing: 0.8, color: SGTColors.textMuted),
              ),
              const Spacer(),
              Text(
                mission.totalWaypoints > 0
                    ? '${mission.currentWaypoint} / ${mission.totalWaypoints}'
                    : 'NONE',
                style: const TextStyle(
                  fontFamily: 'Google Sans',
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: SGTColors.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MissionControls extends StatelessWidget {
  final PatrolRoute activeRoute;

  const _MissionControls({required this.activeRoute});

  @override
  Widget build(BuildContext context) {
    final drone = context.watch<DroneProvider>();
    final gcs = context.watch<GcsClientProvider>();
    final mission = context.watch<MissionProvider>();
    final flightReady = drone.useMock ? drone.isConnected : gcs.isConnected;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: SGTColors.surface,
        border: Border(top: BorderSide(color: SGTColors.border, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (mission.isHolding) ...[
            _HoldBanner(mission: mission, drone: drone),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'FLIGHT CONTROLLER STATUS',
                      style: TextStyle(
                        fontFamily: 'Google Sans',
                        fontSize: 8,
                        letterSpacing: 1.0,
                        color: SGTColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      mission.statusMessage.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Google Sans',
                        fontSize: 10,
                        color: SGTColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: 100,
                child: _MissionBtn(
                  icon: Icons.upload_outlined,
                  label: 'UPLOAD',
                  enabled: flightReady && mission.canUpload && activeRoute.waypoints.isNotEmpty,
                  onTap: () => mission.uploadMission(
                    activeRoute,
                    useMock: drone.useMock,
                    gcs: gcs,
                    drone: drone,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 100,
                child: _MissionBtn(
                  icon: Icons.play_arrow_outlined,
                  label: 'ENGAGE',
                  enabled: flightReady && mission.canStart,
                  primary: true,
                  onTap: () => mission.startMission(
                    useMock: drone.useMock,
                    gcs: gcs,
                    drone: drone,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 100,
                child: _MissionBtn(
                  icon: Icons.stop_outlined,
                  label: 'HALT',
                  enabled: flightReady && mission.canStop,
                  danger: mission.canStop,
                  onTap: () => mission.stopMission(
                    useMock: drone.useMock,
                    gcs: gcs,
                    drone: drone,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HoldBanner extends StatelessWidget {
  final MissionProvider mission;
  final DroneProvider drone;
  const _HoldBanner({required this.mission, required this.drone});

  @override
  Widget build(BuildContext context) {
    final isPanic = mission.isPanicHold;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isPanic ? SGTColors.dangerBg : SGTColors.surfaceRaised,
        border: Border.all(
          color: isPanic ? SGTColors.danger : SGTColors.textPrimary,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isPanic ? Icons.crisis_alert : Icons.search,
            size: 14,
            color: isPanic ? SGTColors.danger : SGTColors.textPrimary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isPanic
                  ? 'PANIC RESPONSE ACTIVE / HOLDING POSITION OVER TARGET'
                  : 'INVESTIGATION HOLD / PATROL WILL RESUME UPON TIMER EXPIRATION',
              style: TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 9,
                fontWeight: FontWeight.w500,
                color: isPanic ? SGTColors.danger : SGTColors.textPrimary,
              ),
            ),
          ),
          if (isPanic)
            GestureDetector(
              onTap: () => mission.resumePatrol(useMock: drone.useMock, drone: drone),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: SGTColors.dangerBg,
                  border: Border.all(color: SGTColors.danger, width: 1),
                ),
                child: const Text(
                  'RESUME ROUTE',
                  style: TextStyle(fontFamily: 'Google Sans', fontSize: 9, letterSpacing: 0.8, color: SGTColors.danger, fontWeight: FontWeight.w500),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MissionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final bool primary;
  final bool danger;
  final VoidCallback onTap;

  const _MissionBtn({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
    this.primary = false,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = danger && enabled
        ? SGTColors.danger
        : (primary && enabled
            ? SGTColors.textPrimary
            : (enabled ? SGTColors.borderLight : SGTColors.border));

    final textColor = danger && enabled
        ? SGTColors.danger
        : (enabled ? SGTColors.textPrimary : SGTColors.textMuted);

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: enabled ? SGTColors.surfaceRaised : SGTColors.surface,
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: textColor),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 9,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w500,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}