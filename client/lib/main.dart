import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'api_client.dart';
import 'models.dart';
//import 'notifications.dart';
import 'screens.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  ApiClient.instance.configure(
    baseUrl: 'http://127.0.0.1:8090',
    siteId: 'stellenbosch',
  );

  //await PushNotifications.init();

  runApp(
    ChangeNotifierProvider(
      create: (_) => ClientDataProvider(),
      child: const SGTClientApp(),
    ),
  );
}

class SGTClientApp extends StatelessWidget {
  const SGTClientApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SGT Client',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF000000),
        fontFamily: 'Google Sans',
        colorScheme: const ColorScheme.dark(
          primary: Colors.white,
          secondary: Color(0xFFD4D4D8),
          surface: Color(0xFF0A0A0C),
          error: Color(0xFFEF4444),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF000000),
          elevation: 0,
          foregroundColor: Colors.white,
          centerTitle: false,
          titleTextStyle: TextStyle(
            fontFamily: 'Google Sans',
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.5,
          ),
        ),
      ),
      home: const _AppShell(),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell();

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  int _index = 0;

  static const _titles = ['STATUS', 'ALERTS', 'REPORTS', 'SETTINGS'];
  static const _screens = [
    HomeScreen(),
    AlertsScreen(),
    ReportsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final navItems = [
      (icon: Icons.shield_outlined, label: 'STATUS'),
      (icon: Icons.notifications_outlined, label: 'ALERTS'),
      (icon: Icons.bar_chart_outlined, label: 'REPORTS'),
      (icon: Icons.settings_outlined, label: 'SETTINGS'),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        titleSpacing: 20,
        title: Text(_titles[_index]),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFF27272A)),
        ),
      ),
      body: _screens[_index],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF000000),
          border: Border(top: BorderSide(color: Color(0xFF27272A), width: 1)),
        ),
        child: SafeArea(
          child: Row(
            children: navItems.asMap().entries.map((entry) {
              final i = entry.key;
              final item = entry.value;
              final isActive = _index == i;

              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _index = i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.icon,
                          size: 18,
                          color: isActive ? Colors.white : const Color(0xFF71717A),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.label,
                          style: TextStyle(
                            fontFamily: 'Google Sans',
                            fontSize: 9,
                            letterSpacing: 1.0,
                            fontWeight: isActive ? FontWeight.w500 : FontWeight.w400,
                            color: isActive ? Colors.white : const Color(0xFF71717A),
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