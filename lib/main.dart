import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import 'theme/theme.dart';
import 'providers/drone_provider.dart';
import 'providers/mission_provider.dart';
import 'providers/detection_provider.dart';
import 'screens/home_screen.dart';
import 'screens/intelligence_screen.dart';
import 'screens/mission_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/routes_screen.dart';
import 'screens/login_screen.dart';
import 'providers/ros_provider.dart';
import 'providers/route_provider.dart';
import 'providers/gemini_provider.dart';
import 'providers/gcs_client_provider.dart';

void main() {
  print('[SGT] main() started');
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) {
          print('[SGT] Creating OperatorSession');
          return OperatorSession();
        }),
        ChangeNotifierProvider(create: (_) {
          print('[SGT] Creating RouteProvider');
          return RouteProvider();
        }),
        ChangeNotifierProvider(create: (_) {
          print('[SGT] Creating DroneProvider');
          final provider = DroneProvider();
          // Real flight, not simulation. With useMock true, home_screen's
          // ARM/TAKEOFF route to DroneProvider's mock instead of
          // gcs.arm()/gcs.takeoff(), and flightReady gates on the mock's
          // connection state — which is why those buttons appeared dead
          // while the identical ones in Settings (always gcs.*) worked.
          // DroneProvider stays registered for mock-route visuals and
          // map-marker cosmetics only.
          provider.useMock = false;
          provider.connect();
          return provider;
        }),
        ChangeNotifierProvider(create: (_) {
          print('[SGT] Creating MissionProvider');
          return MissionProvider();
        }),
        ChangeNotifierProvider(create: (_) {
          print('[SGT] Creating DetectionProvider');
          return DetectionProvider();
        }),
        ChangeNotifierProvider(
          lazy: false,
          create: (_) {
            print('[SGT] Creating RosProvider');
            final provider = RosProvider();
            provider.connect();
            return provider;
          },
        ),
        ChangeNotifierProvider(create: (_) {
          print('[SGT] Creating GeminiProvider');
          final provider = GeminiProvider();
          provider.connect();
          return provider;
        }),
        ChangeNotifierProvider(create: (_) {
          print('[SGT] Creating GcsClientProvider');
          final provider = GcsClientProvider();
          provider.connect();
          return provider;
        }),
      ],
      child: const _ProviderWiring(child: SGTPatrolApp()),
    ),
  );
}

class _ProviderWiring extends StatefulWidget {
  final Widget child;
  const _ProviderWiring({required this.child});

  @override
  State<_ProviderWiring> createState() => _ProviderWiringState();
}

class _ProviderWiringState extends State<_ProviderWiring> {
  bool _wired = false;

  @override
  Widget build(BuildContext context) {
    if (!_wired) {
      final detection = context.read<DetectionProvider>();
      final drone = context.read<DroneProvider>();
      final ros = context.read<RosProvider>();
      final mission = context.read<MissionProvider>();
      final gcs = context.read<GcsClientProvider>();

      detection.onInvestigateRequested = (lat, lng) {
        mission.holdAt(lat: lat, lng: lng, useMock: drone.useMock, gcs: gcs, drone: drone);
      };

      detection.onFocusRequested = (lat, lng, reason) {
        drone.focusOn(lat: lat, lng: lng, reason: reason);
      };

      detection.getDronePosition = () => (lat: drone.latitude, lng: drone.longitude);

      ros.onDispatchDrone = (reason, confidence) {
        detection.triggerPanic(
          lat: drone.latitude != 0.0 ? drone.latitude : null,
          lng: drone.longitude != 0.0 ? drone.longitude : null,
        );
        if (!drone.useMock && drone.latitude != 0.0) {
          drone.focusOn(
            lat: drone.latitude,
            lng: drone.longitude,
            reason: '$reason detected ($confidence% confidence)',
          );
        }
        print('[SGT] Auto-dispatch: drone investigating $reason');
      };

      ros.onRaiseAlert = (reason, confidence) {
        print('[SGT] ROS alert: $reason ($confidence%)');
      };

      // Automatic panic dispatch. gcs_web.py polls the VM for pending
      // panic alerts and exposes them via GcsClientProvider.alerts; the
      // provider dispatches on arrival rather than waiting for an
      // operator to confirm (_maybeAutoDispatch, called from the alert
      // poll). The TX16S companion switch still gates it.
      //
      // This hook fires just before the dispatch request goes out. A
      // gcs_web.py dispatch and a MissionProvider patrol command the
      // same airframe over independent MAVLink paths with nothing on the
      // FC arbitrating between them, so the local mission is stood down
      // here first. A panic outranks a patrol.
      gcs.onAutoDispatch = (alert) {
        if (mission.state == MissionState.executing ||
            mission.state == MissionState.holding) {
          // Not stopMission(): its RTL would fight the dispatch that is
          // about to launch. Clear local state only.
          mission.abandonForRemoteDispatch();
        }
        print('[SGT] Auto-dispatching to panic alert ${alert.id} '
            '(${alert.lat}, ${alert.lon})');
      };

      _wired = true;
    }
    return widget.child;
  }
}

final _router = GoRouter(
  initialLocation: '/',
  routes: [
    ShellRoute(
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
        GoRoute(path: '/mission', builder: (_, __) => const MissionScreen()),
        GoRoute(path: '/routes', builder: (_, __) => const RoutesScreen()),
        GoRoute(path: '/intelligence', builder: (_, __) => const IntelligenceScreen()),
        GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
      ],
    ),
  ],
);

class SGTPatrolApp extends StatelessWidget {
  const SGTPatrolApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'SGT Patrol',
      debugShowCheckedModeBanner: false,
      theme: SGTTheme.dark,
      routerConfig: _router,
      builder: (context, child) => AuthGate(child: child ?? const SizedBox.shrink()),
    );
  }
}

class AppShell extends StatelessWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();

    final navItems = [
      (icon: Icons.flight, label: 'FLY', path: '/'),
      (icon: Icons.map_outlined, label: 'MISSION', path: '/mission'),
      (icon: Icons.route_outlined, label: 'ROUTES', path: '/routes'),
      (icon: Icons.analytics_outlined, label: 'INTEL', path: '/intelligence'),
      (icon: Icons.settings_outlined, label: 'SETTINGS', path: '/settings'),
    ];

    return Scaffold(
      body: child,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: SGTColors.navyDeep,
          border: Border(top: BorderSide(color: SGTColors.border, width: 1)),
        ),
        child: SafeArea(
          child: Row(
            children: navItems.map((item) {
              final isActive = location == item.path;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => context.go(item.path),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.icon,
                          size: 18,
                          color: isActive ? SGTColors.textPrimary : SGTColors.textMuted,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.label,
                          style: TextStyle(
                            fontFamily: 'Google Sans',
                            fontSize: 9,
                            letterSpacing: 1.0,
                            fontWeight: isActive ? FontWeight.w500 : FontWeight.w400,
                            color: isActive ? SGTColors.textPrimary : SGTColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}