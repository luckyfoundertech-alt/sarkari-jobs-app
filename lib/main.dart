import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'models.dart';
import 'screens.dart';
import 'job_service.dart';

void main() => runApp(const SarkariJobsApp());

class SarkariJobsApp extends StatelessWidget {
  const SarkariJobsApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Sarkari Jobs',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF142B4A),
        surface: const Color(0xFFF5F7FB),
      ),
      scaffoldBackgroundColor: const Color(0xFFF5F7FB),
      textTheme: GoogleFonts.interTextTheme(),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF5F7FB),
        foregroundColor: Color(0xFF142B4A),
        elevation: 0,
      ),
    ),
    home: const MainShell(),
  );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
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
  void initState() {
    super.initState();
    _loadSaved();
    _refresh();
  }

  Future<void> _loadSaved() async {
    final ids = await JobService.loadSaved();
    if (mounted) setState(() => saved = ids);
  }

  Future<void> _refresh() async {
    if (mounted) setState(() { loading = true; error = null; });
    try {
      final result = await JobService.fetchJobs();
      if (mounted) setState(() {
        jobs = result;
        loading = false;
        lastUpdated = DateTime.now();
      });
    } catch (e) {
      if (mounted) setState(() {
        error = e.toString().replaceFirst('Exception: ', '');
        loading = false;
      });
    }
  }

  Future<void> _toggleSave(String id) async {
    setState(() {
      if (!saved.add(id)) saved.remove(id);
    });
    await JobService.saveSaved(saved);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        jobs: jobs, saved: saved, loading: loading, error: error,
        onSave: _toggleSave, onRefresh: _refresh, lastUpdated: lastUpdated,
      ),
      SavedScreen(jobs: jobs, saved: saved, onSave: _toggleSave),
      UpdatesScreen(jobs: jobs, onRefresh: _refresh),
      const ProfileScreen(),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: tab, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.bookmark_border), selectedIcon: Icon(Icons.bookmark), label: 'Saved'),
          NavigationDestination(icon: Icon(Icons.notifications_none), selectedIcon: Icon(Icons.notifications), label: 'Updates'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
