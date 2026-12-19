import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';
import 'auth_screen.dart';
import 'models.dart';
import 'screens.dart';
import 'job_service.dart';

void main() => runApp(const SarkariJobsApp());

class SarkariJobsApp extends StatefulWidget {
  const SarkariJobsApp({super.key});
  @override
  State<SarkariJobsApp> createState() => _SarkariJobsAppState();
}

class _SarkariJobsAppState extends State<SarkariJobsApp> {
  AuthUser? _user;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final user = await AuthService.currentUser();
    if (mounted) setState(() { _user = user; _ready = true; });
  }

  ThemeData _theme() {
    const ink = Color(0xFF173B63);
    final scheme = ColorScheme.fromSeed(seedColor: ink, brightness: Brightness.light, surface: const Color(0xFFF5F7FB));
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF5F7FB),
      textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme),
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF5F7FB), foregroundColor: ink, elevation: 0),
      cardTheme: CardThemeData(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFE8EDF4)))),
      inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Sarkari Jobs',
    theme: _theme(),
    themeMode: ThemeMode.light,
    home: !_ready
      ? const Scaffold(body: Center(child: CircularProgressIndicator()))
      : (_user == null
          ? AuthScreen(onAuthenticated: (u) => setState(() => _user = u))
          : MainShell(user: _user!, onSignOut: () async { await AuthService.signOut(); if (mounted) setState(() => _user = null); })),
  );
}

class MainShell extends StatefulWidget {
  final AuthUser user;
  final Future<void> Function() onSignOut;
  const MainShell({super.key, required this.user, required this.onSignOut});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int tab = 0;
  List<Job> jobs = [];
  Set<String> saved = {};
  bool loading = true;
  String? error;
  DateTime? lastUpdated;

  @override
  void initState() { super.initState(); _loadSaved(); _refresh(); }

  Future<void> _loadSaved() async { final ids = await JobService.loadSaved(); if (mounted) setState(() => saved = ids); }

  Future<void> _refresh() async {
    if (mounted) setState(() { loading = true; error = null; });
    try { final result = await JobService.fetchJobs(); if (mounted) setState(() { jobs = result; loading = false; lastUpdated = DateTime.now(); }); }
    catch (e) { if (mounted) setState(() { error = e.toString().replaceFirst('Exception: ', ''); loading = false; }); }
  }

  Future<void> _toggleSave(String id) async { setState(() { if (!saved.add(id)) saved.remove(id); }); await JobService.saveSaved(saved); }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(jobs: jobs, saved: saved, loading: loading, error: error, onSave: _toggleSave, onRefresh: _refresh, lastUpdated: lastUpdated, user: widget.user, onProfile: () => setState(() => tab = 3)),
      SavedScreen(jobs: jobs, saved: saved, onSave: _toggleSave),
      UpdatesScreen(jobs: jobs, onRefresh: _refresh),
      ProfileScreen(user: widget.user, onSignOut: widget.onSignOut),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: tab, children: pages)),
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (v) => setState(() => tab = v), destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.bookmark_border), selectedIcon: Icon(Icons.bookmark), label: 'Saved'),
        NavigationDestination(icon: Icon(Icons.notifications_none), selectedIcon: Icon(Icons.notifications), label: 'Updates'),
        NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
      ]),
    );
  }
}
