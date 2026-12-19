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
  ThemeMode _mode = ThemeMode.system;
  AuthUser? _user;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final p = await SharedPreferences.getInstance();
    final dark = p.getBool('dark_theme');
    final user = await AuthService.currentUser();
    if (mounted) setState(() { _mode = dark == null ? ThemeMode.system : (dark ? ThemeMode.dark : ThemeMode.light); _user = user; _ready = true; });
  }

  Future<void> _setTheme(bool dark) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('dark_theme', dark);
    if (mounted) setState(() => _mode = dark ? ThemeMode.dark : ThemeMode.light);
  }

  ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF174477), brightness: brightness, surface: dark ? const Color(0xFF101722) : const Color(0xFFF5F7FB));
    return ThemeData(useMaterial3: true, brightness: brightness, colorScheme: scheme, scaffoldBackgroundColor: scheme.surface, textTheme: GoogleFonts.interTextTheme(ThemeData(brightness: brightness).textTheme), cardTheme: CardThemeData(color: dark ? const Color(0xFF1A2635) : Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: dark ? const Color(0xFF29384A) : const Color(0xFFE8EDF4)))), inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: dark ? const Color(0xFF1A2635) : Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)));
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: 'Sarkari Jobs', theme: _theme(Brightness.light), darkTheme: _theme(Brightness.dark), themeMode: _mode,
    home: !_ready ? const Scaffold(body: Center(child: CircularProgressIndicator())) : (_user == null ? AuthScreen(onAuthenticated: (u) => setState(() => _user = u)) : MainShell(user: _user!, themeMode: _mode, onThemeChanged: _setTheme, onSignOut: () async { await AuthService.signOut(); if (mounted) setState(() => _user = null); })),
  );
}

class MainShell extends StatefulWidget {
  final AuthUser user;
  final ThemeMode themeMode;
  final ValueChanged<bool> onThemeChanged;
  final Future<void> Function() onSignOut;
  const MainShell({super.key, required this.user, required this.themeMode, required this.onThemeChanged, required this.onSignOut});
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
    final profile = [
      HomeScreen(jobs: jobs, saved: saved, loading: loading, error: error, onSave: _toggleSave, onRefresh: _refresh, lastUpdated: lastUpdated, user: widget.user, onProfile: () => setState(() => tab = 3)),
      SavedScreen(jobs: jobs, saved: saved, onSave: _toggleSave),
      UpdatesScreen(jobs: jobs, onRefresh: _refresh),
      ProfileScreen(user: widget.user, darkMode: widget.themeMode == ThemeMode.dark, onThemeChanged: widget.onThemeChanged, onSignOut: widget.onSignOut),
    ];
    return Scaffold(body: SafeArea(child: IndexedStack(index: tab, children: profile)), bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (v) => setState(() => tab = v), destinations: const [
      NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
      NavigationDestination(icon: Icon(Icons.bookmark_border), selectedIcon: Icon(Icons.bookmark), label: 'Saved'),
      NavigationDestination(icon: Icon(Icons.notifications_none), selectedIcon: Icon(Icons.notifications), label: 'Updates'),
      NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
    ]));
  }
}
