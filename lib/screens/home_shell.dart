import 'package:flutter/material.dart';
import '../services/api_client.dart';
import 'assistant_tab.dart';
import 'dashboard_tab.dart';
import 'exercise_tab.dart';
import 'logbook_tab.dart';
import 'profile_tab.dart';

class HomeShell extends StatefulWidget {
  final Future<void> Function() onLoggedOut;

  const HomeShell({super.key, required this.onLoggedOut});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _api = ApiClient();
  int _tabIndex = 0;
  bool _loading = true;
  Map<String, dynamic>? _session;
  Map<String, dynamic>? _logsData;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final results = await Future.wait([
        _api.getSession(),
        _api.getDailyLogs(),
      ]);
      if (mounted) {
        setState(() {
          _session = results[0];
          _logsData = results[1];
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final user = (_session?['user'] as Map<String, dynamic>?) ?? {};
    final firstName = (user['fullName']?.toString() ?? 'Paciente').split(' ').first;
    final days = _session?['daysSinceSurgery'];

    final tabs = [
      DashboardTab(
        session: _session ?? {},
        logsData: _logsData ?? {},
        onRefresh: _refresh,
        onOpenAssistant: () => setState(() => _tabIndex = 3),
      ),
      LogbookTab(
        logsData: _logsData ?? {},
        onRefresh: _refresh,
      ),
      ExerciseTab(
        session: _session ?? {},
        logsData: _logsData ?? {},
        onRefresh: _refresh,
      ),
      AssistantTab(session: _session ?? {}),
      ProfileTab(
        session: _session ?? {},
        onRefresh: _refresh,
        onLogout: widget.onLoggedOut,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('ASCLEPIUS', style: TextStyle(fontSize: 10, letterSpacing: 1.8)),
            Text('Hola, $firstName', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          ],
        ),
        actions: [
          if (days != null)
            Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFD7F06C).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Día $days',
                style: const TextStyle(
                  color: Color(0xFFE2F88B),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: tabs[_tabIndex],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.book_outlined), label: 'Bitácora'),
          NavigationDestination(icon: Icon(Icons.directions_walk_outlined), label: 'Ejercicio'),
          NavigationDestination(icon: Icon(Icons.smart_toy_outlined), label: 'Asistente'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Perfil'),
        ],
      ),
    );
  }
}
