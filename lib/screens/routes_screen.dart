import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../theme/theme.dart';
import '../providers/route_provider.dart';
import '../models/patrol_route.dart';

class RoutesScreen extends StatelessWidget {
  const RoutesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final routeProvider = context.watch<RouteProvider>();

    return Scaffold(
      backgroundColor: SGTColors.navyDeep,
      appBar: AppBar(
        titleSpacing: 20,
        title: const Text(
          'PATROL ROUTES',
          style: TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.5,
          ),
        ),
        actions: [
          if (routeProvider.loaded)
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Row(
                children: [
                  Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: SGTColors.textPrimary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  const Text(
                    'DATABASE SYNCED',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 9,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w500,
                      color: SGTColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: routeProvider.loaded
          ? _RoutesContent(routes: routeProvider.savedRoutes)
          : const Center(
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: SGTColors.textPrimary,
              ),
            ),
    );
  }
}

class _RoutesContent extends StatelessWidget {
  final List<PatrolRoute> routes;

  const _RoutesContent({required this.routes});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            wide ? 42 : 20,
            24,
            wide ? 42 : 20,
            36,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _RoutesHeader(),
                  const SizedBox(height: 24),
                  if (routes.isEmpty)
                    const _EmptyRoutes()
                  else
                    _RouteGrid(
                      routes: routes,
                      wide: wide,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RoutesHeader extends StatelessWidget {
  const _RoutesHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 32,
              height: 1,
              color: SGTColors.textPrimary,
            ),
            const SizedBox(width: 10),
            const Text(
              'MISSION PROFILES',
              style: TextStyle(
                fontFamily: 'Google Sans',
                fontSize: 9,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w500,
                color: SGTColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Text(
          'Saved Patrol Routes',
          style: TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 24,
            height: 1.1,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.5,
            color: SGTColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Manage perimeter corridors and flight routes stored for ARGUS aircraft.',
          style: TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 11,
            color: SGTColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _RouteGrid extends StatelessWidget {
  final List<PatrolRoute> routes;
  final bool wide;

  const _RouteGrid({
    required this.routes,
    required this.wide,
  });

  @override
  Widget build(BuildContext context) {
    if (!wide) {
      return Column(
        children: routes
            .map(
              (route) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _RouteCard(route: route),
              ),
            )
            .toList(),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: routes.length,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 540,
        mainAxisExtent: 220,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemBuilder: (context, index) {
        return _RouteCard(route: routes[index]);
      },
    );
  }
}

class _RouteCard extends StatelessWidget {
  final PatrolRoute route;

  const _RouteCard({required this.route});

  String _dateLabel(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SGTColors.surfaceRaised,
        border: Border.all(
          color: SGTColors.border,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  route.name.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Google Sans',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.6,
                    color: SGTColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                tooltip: 'Route options',
                color: SGTColors.surface,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                  side: BorderSide(color: SGTColors.border, width: 1),
                ),
                icon: const Icon(
                  Icons.more_horiz,
                  size: 18,
                  color: SGTColors.textMuted,
                ),
                onSelected: (value) async {
                  if (value == 'delete') {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: SGTColors.surface,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero,
                          side: BorderSide(color: SGTColors.border, width: 1),
                        ),
                        title: const Text(
                          'DELETE PATROL ROUTE?',
                          style: TextStyle(
                            fontFamily: 'Google Sans',
                            color: SGTColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 1.0,
                          ),
                        ),
                        content: Text(
                          'Permanently purge "${route.name}" from local database?',
                          style: const TextStyle(
                            fontFamily: 'Google Sans',
                            color: SGTColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('CANCEL', style: TextStyle(fontFamily: 'Google Sans', color: SGTColors.textMuted, fontSize: 10)),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('PURGE', style: TextStyle(fontFamily: 'Google Sans', color: SGTColors.danger, fontSize: 10, fontWeight: FontWeight.w500)),
                          ),
                        ],
                      ),
                    );

                    if (confirmed == true && context.mounted) {
                      await context.read<RouteProvider>().deleteRoute(route.id);

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Purged "${route.name}"'),
                            backgroundColor: SGTColors.surface,
                          ),
                        );
                      }
                    }
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          size: 15,
                          color: SGTColors.danger,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'DELETE ROUTE',
                          style: TextStyle(
                            fontFamily: 'Google Sans',
                            fontSize: 10,
                            letterSpacing: 0.8,
                            fontWeight: FontWeight.w500,
                            color: SGTColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              _RouteStat(
                label: 'WAYPOINTS',
                value: '${route.waypoints.length}',
              ),
              const SizedBox(width: 20),
              _RouteStat(
                label: 'AIRSPEED',
                value: '${route.flightSpeedMs.toStringAsFixed(1)} M/S',
              ),
              const SizedBox(width: 20),
              _RouteStat(
                label: 'TIMESTAMP',
                value: _dateLabel(route.createdAt),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: SGTColors.navyDeep,
                border: Border.all(color: SGTColors.border, width: 1),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.route_outlined,
                    size: 14,
                    color: SGTColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      route.waypoints.isEmpty
                          ? 'EMPTY CORRIDOR'
                          : '${route.waypoints.length} WAYPOINTS STAGED',
                      style: const TextStyle(
                        fontFamily: 'Google Sans',
                        fontSize: 9,
                        color: SGTColors.textSecondary,
                      ),
                    ),
                  ),
                  Text(
                    route.waypoints.isEmpty ? 'INCOMPLETE' : 'READY',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 9,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w500,
                      color: route.waypoints.isEmpty
                          ? SGTColors.textMuted
                          : SGTColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          GestureDetector(
            onTap: route.waypoints.isEmpty ? null : () => context.go('/mission'),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                color: route.waypoints.isEmpty ? SGTColors.surface : SGTColors.surfaceRaised,
                border: Border.all(
                  color: route.waypoints.isEmpty ? SGTColors.border : SGTColors.textPrimary,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.map_outlined,
                    size: 13,
                    color: route.waypoints.isEmpty ? SGTColors.textMuted : SGTColors.textPrimary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'LOAD INTO MISSION PLANNER',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 9,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w500,
                      color: route.waypoints.isEmpty ? SGTColors.textMuted : SGTColors.textPrimary,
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
}

class _RouteStat extends StatelessWidget {
  final String label;
  final String value;

  const _RouteStat({
    required this.label,
    required this.value,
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
            color: SGTColors.textMuted,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 10,
            fontWeight: FontWeight.w400,
            color: SGTColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _EmptyRoutes extends StatelessWidget {
  const _EmptyRoutes();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 48),
      decoration: BoxDecoration(
        color: SGTColors.surface,
        border: Border.all(color: SGTColors.border, width: 1),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.route_outlined,
            size: 28,
            color: SGTColors.textMuted,
          ),
          const SizedBox(height: 14),
          const Text(
            'NO SAVED PATROL CORRIDORS',
            style: TextStyle(
              fontFamily: 'Google Sans',
              fontSize: 11,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w500,
              color: SGTColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Plot waypoints in Mission Planner and store them as repeatable patrol patterns.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Google Sans',
              fontSize: 11,
              color: SGTColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () => context.go('/mission'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: SGTColors.surfaceRaised,
                border: Border.all(color: SGTColors.textPrimary, width: 1),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.map_outlined, size: 14, color: SGTColors.textPrimary),
                  SizedBox(width: 8),
                  Text(
                    'OPEN MISSION PLANNER',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 9,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w500,
                      color: SGTColors.textPrimary,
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
}