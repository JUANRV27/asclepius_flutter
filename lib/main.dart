import 'package:flutter/material.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/api_client.dart';

void main() {
  runApp(const RecuperaApp());
}

class RecuperaApp extends StatelessWidget {
  const RecuperaApp({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryTeal = Color(0xFF173F39);
    const limeAccent = Color(0xFFD7F06C);

    return MaterialApp(
      title: 'Asclepius · Bariatric Care',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryTeal,
          primary: primaryTeal,
          secondary: limeAccent,
          surface: const Color(0xFFF4F7F6),
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7F6),
        appBarTheme: const AppBarTheme(
          backgroundColor: primaryTeal,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  final _api = ApiClient();
  bool _checking = true;
  bool _authenticated = false;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    try {
      final token = await _api.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) setState(() => _checking = false);
        return;
      }
      final session = await _api.getSession();
      final isAuth = session['authenticated'] == true;
      if (mounted) {
        setState(() {
          _authenticated = isAuth;
          _checking = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _authenticated = false;
          _checking = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!_authenticated) {
      return LoginScreen(
        onLoggedIn: () => setState(() => _authenticated = true),
      );
    }

    return HomeShell(
      onLoggedOut: () async {
        await _api.clearToken();
        if (mounted) setState(() => _authenticated = false);
      },
    );
  }
}
