import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'models.dart';
import 'auth_service.dart';

const ink = Color(0xFF142B4A);
const muted = Color(0xFF718096);
const border = Color(0xFFE8EDF4);

class HomeScreen extends StatefulWidget {
  final List<Job> jobs;
  final Set<String> saved;
  final bool loading;
  final String? error;
  final Future<void> Function(String) onSave;
  final Future<void> Function() onRefresh;
  final DateTime? lastUpdated;
  final AuthUser user;
  final VoidCallback onProfile;

  const HomeScreen({
    super.key,
    required this.jobs,
    required this.saved,
    required this.loading,
    required this.error,
    required this.onSave,
    required this.onRefresh,
    required this.lastUpdated,
    required this.user,
    required this.onProfile,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String category = 'All';
  String query = '';

  @override
  Widget build(BuildContext context) {
    final jobs = widget.jobs.where((job) {
      final matchesCategory = category == 'All' || job.category == category;
      final text = '${job.title} ${job.organization} ${job.category}'.toLowerCase();
      return matchesCategory && text.contains(query.toLowerCase());
    }).toList();

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(14)),
                      child: const Icon(Icons.account_balance, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('SARKARI JOBS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.1, color: ink)),
                        Text('Official recruitment notices in one place', style: TextStyle(fontSize: 11, color: muted)),
                      ],
                    )),
                    IconButton(onPressed: widget.onRefresh, icon: const Icon(Icons.refresh)),
                    const SizedBox(width: 4),
                    FutureBuilder<Map<String, String>>(future: AuthService.profile(), builder: (context, snapshot) { final photo = snapshot.data?['photo'] ?? ''; final letter = widget.user.displayName.isNotEmpty ? widget.user.displayName[0] : widget.user.email[0]; return InkWell(onTap: widget.onProfile, borderRadius: BorderRadius.circular(30), child: CircleAvatar(radius: 21, backgroundImage: _profileImage(photo), child: _profileImage(photo) != null ? null : Text(letter.toUpperCase()))); }),
                  ]),
                  const SizedBox(height: 22),
                  const Text('Find your next', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, color: ink)),
                  const Text('government opportunity', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, color: ink)),
                  const SizedBox(height: 15),
                  TextField(
                    onChanged: (value) => setState(() => query = value),
                    decoration: InputDecoration(
                      hintText: 'Search jobs, departments, exams...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true, fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [ink, Color(0xFF285B88)]),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(children: [
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Verified-source notice feed', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                          SizedBox(height: 5),
                          Text('Notices are collected from official recruitment websites. Always confirm details in the original PDF.', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        ],
                      )),
                      Icon(Icons.verified_outlined, size: 42, color: Colors.white),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  const Text('Explore categories', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: ink)),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: categories.map((item) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(item),
                          selected: category == item,
                          onSelected: (_) => setState(() => category = item),
                          selectedColor: ink,
                          labelStyle: TextStyle(color: category == item ? Colors.white : ink, fontWeight: FontWeight.w600),
                          backgroundColor: Colors.white,
                          side: BorderSide.none,
                        ),
                      )).toList(),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(children: [
                    const Expanded(child: Text('Latest official notices', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: ink))),
                    Text('${jobs.length} found', style: const TextStyle(color: muted, fontSize: 12)),
                  ]),
                  if (widget.lastUpdated != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('Feed checked: ${TimeOfDay.fromDateTime(widget.lastUpdated!).format(context)}', style: const TextStyle(color: muted, fontSize: 11)),
                    ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
          if (widget.loading && widget.jobs.isEmpty)
            const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator())),
          if (widget.error != null && widget.jobs.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _MessageState(
                icon: Icons.cloud_off_outlined,
                title: 'Notice feed could not load',
                message: widget.error!,
                action: 'Retry',
                onAction: widget.onRefresh,
              ),
            ),
          if (!widget.loading && widget.error == null && jobs.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _MessageState(
                icon: Icons.search_off,
                title: 'No notices found',
                message: widget.jobs.isEmpty ? 'No official notices have been indexed yet. Pull down to refresh.' : 'Try another search or category.',
                action: 'Refresh',
                onAction: widget.onRefresh,
              ),
            ),
          if (jobs.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => JobCard(
                    job: jobs[index],
                    saved: widget.saved.contains(jobs[index].id),
                    onSave: () => widget.onSave(jobs[index].id),
                  ),
                  childCount: jobs.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class JobCard extends StatelessWidget {
  final Job job;
  final bool saved;
  final VoidCallback onSave;

  const JobCard({super.key, required this.job, required this.saved, required this.onSave});

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    elevation: 0,
    color: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: border)),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => JobDetailsScreen(job: job, saved: saved, onSave: onSave))),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(color: const Color(0xFFEAF0F8), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.account_balance_outlined, color: ink),
            ),
            const SizedBox(width: 11),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(job.organization, style: const TextStyle(fontSize: 11, color: muted)),
              Text(job.category, style: const TextStyle(fontSize: 12, color: ink, fontWeight: FontWeight.bold)),
            ])),
            IconButton(onPressed: onSave, icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border, color: ink)),
          ]),
          const SizedBox(height: 12),
          Text(job.title, style: const TextStyle(fontSize: 16, color: ink, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Wrap(spacing: 14, runSpacing: 8, children: [
            _meta(Icons.school_outlined, job.qualification),
            _meta(Icons.location_on_outlined, job.location),
            _meta(Icons.calendar_today_outlined, job.lastDate),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(color: job.status == 'Open' ? const Color(0xFFE6F5EC) : const Color(0xFFFFF3DD), borderRadius: BorderRadius.circular(20)),
              child: Text(job.status, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: job.status == 'Open' ? Colors.green.shade800 : Colors.brown)),
            ),
            const Spacer(),
            const Text('VIEW DETAILS', style: TextStyle(color: Color(0xFF245A8A), fontWeight: FontWeight.w800, fontSize: 11)),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_forward, size: 17, color: Color(0xFF245A8A)),
          ]),
        ]),
      ),
    ),
  );

  Widget _meta(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [Icon(icon, size: 13, color: muted), const SizedBox(width: 4), SizedBox(width: 135, child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: muted)))],
  );
}

class JobDetailsScreen extends StatelessWidget {
  final Job job;
  final bool saved;
  final VoidCallback onSave;

  const JobDetailsScreen({super.key, required this.job, required this.saved, required this.onSave});

  Future<void> _open(BuildContext context, String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Official link is not available.')));
      return;
    }
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open official website.')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Job details'), actions: [IconButton(onPressed: onSave, icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border))]),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('OFFICIAL RECRUITMENT NOTICE', style: TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 1)),
          const SizedBox(height: 10),
          Text(job.title, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(job.organization, style: const TextStyle(color: Colors.white70)),
        ]),
      ),
      const SizedBox(height: 18),
      _detail('Notice status', job.status),
      _detail('Vacancies', job.vacancies),
      _detail('Qualification', job.qualification),
      _detail('Age limit', job.ageLimit),
      _detail('Application fee', job.fee),
      _detail('Location', job.location),
      _detail('Last date', job.lastDate),
      _detail('Salary / pay', job.salary),
      const SizedBox(height: 14),
      const Text('Notice summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: ink)),
      const SizedBox(height: 8),
      Text(job.description, style: const TextStyle(height: 1.5, color: Color(0xFF526174))),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFFFF5DF), borderRadius: BorderRadius.circular(12)),
        child: const Text('Important: Automatically extracted details may be incomplete. Check the original official notification PDF for exact eligibility, age relaxation, fees, dates and vacancy count before applying.', style: TextStyle(fontSize: 12, color: Color(0xFF76520B))),
      ),
      const SizedBox(height: 8),
      _detail('Official source', job.sourceName),
      const SizedBox(height: 14),
      FilledButton.icon(onPressed: () => _open(context, job.applyUrl.isNotEmpty ? job.applyUrl : job.notificationUrl), icon: const Icon(Icons.open_in_new), label: Text(job.applyUrl.isNotEmpty ? 'Apply online' : 'Open official notice')),
      OutlinedButton.icon(onPressed: () => _open(context, job.notificationUrl), icon: const Icon(Icons.picture_as_pdf_outlined), label: const Text('Open notification')),
      TextButton.icon(onPressed: () => _open(context, job.officialUrl), icon: const Icon(Icons.verified_outlined), label: const Text('Visit source website')),
    ]),
  );

  Widget _detail(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(children: [
      Expanded(child: Text(label, style: const TextStyle(color: muted))),
      Expanded(child: Text(value, textAlign: TextAlign.end, style: const TextStyle(color: ink, fontWeight: FontWeight.w600))),
    ]),
  );
}

class SavedScreen extends StatelessWidget {
  final List<Job> jobs;
  final Set<String> saved;
  final Future<void> Function(String) onSave;

  const SavedScreen({super.key, required this.jobs, required this.saved, required this.onSave});

  @override
  Widget build(BuildContext context) {
    final filtered = jobs.where((job) => saved.contains(job.id)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Saved jobs', style: TextStyle(fontWeight: FontWeight.bold))),
      body: filtered.isEmpty
        ? const Center(child: Text('Your saved official notices will appear here.', style: TextStyle(color: muted)))
        : ListView(padding: const EdgeInsets.all(20), children: filtered.map((job) => JobCard(job: job, saved: true, onSave: () => onSave(job.id))).toList()),
    );
  }
}

class UpdatesScreen extends StatelessWidget {
  final List<Job> jobs;
  final Future<void> Function() onRefresh;

  const UpdatesScreen({super.key, required this.jobs, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final updates = jobs.where((job) => job.category.isNotEmpty).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Latest updates', style: TextStyle(fontWeight: FontWeight.bold)), actions: [IconButton(onPressed: onRefresh, icon: const Icon(Icons.refresh))]),
      body: updates.isEmpty
        ? const Center(child: Text('New official notices will appear here after feed refresh.', style: TextStyle(color: muted)))
        : ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: updates.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final job = updates[index];
              return Card(
                color: Theme.of(context).colorScheme.surface, elevation: 0,
                child: ListTile(
                  leading: const CircleAvatar(backgroundColor: Color(0xFFEAF0F8), child: Icon(Icons.notifications_active_outlined, color: ink)),
                  title: Text(job.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  subtitle: Text('${job.organization} • ${job.status}'),
                ),
              );
            },
          ),
    );
  }
}

class ProfileScreen extends StatefulWidget {
  final AuthUser user;
  final bool darkMode;
  final ValueChanged<bool> onThemeChanged;
  final Future<void> Function() onSignOut;
  const ProfileScreen({super.key, required this.user, required this.darkMode, required this.onThemeChanged, required this.onSignOut});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _photo = TextEditingController();
  bool _loaded = false;

  @override
  void dispose() { _name.dispose(); _phone.dispose(); _photo.dispose(); super.dispose(); }

  Future<void> _load() async {
    if (_loaded) return;
    final p = await AuthService.profile();
    _name.text = p['name'] ?? widget.user.displayName;
    _phone.text = p['phone'] ?? '';
    _photo.text = p['photo'] ?? '';
    if (mounted) setState(() => _loaded = true);
  }

  Future<void> _edit() async {
    await _load();
    if (!mounted) return;
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Edit profile'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'Full name')),
        const SizedBox(height: 10),
        TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Mobile number')),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: () async { final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 82, maxWidth: 900); if (picked != null) { _photo.text = picked.path; if (mounted) setState(() {}); } }, icon: const Icon(Icons.photo_library_outlined), label: const Text('Choose profile photo')),
        TextField(controller: _photo, decoration: const InputDecoration(labelText: 'Photo file path or public image URL')),
        const SizedBox(height: 8),
        const Text('Use a public image URL. Phone number is saved on this device.', style: TextStyle(fontSize: 11)),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () async {
          final uri = Uri.tryParse(_photo.text.trim());
          if (_photo.text.trim().isNotEmpty && !File(_photo.text.trim()).existsSync() && (uri == null || !uri.hasScheme || !['http', 'https'].contains(uri.scheme))) return;
          await AuthService.saveProfile(name: _name.text.trim(), phone: _phone.text.trim(), photoUrl: _photo.text.trim());
          if (ctx.mounted) Navigator.pop(ctx);
          if (mounted) setState(() {});
        }, child: const Text('Save')),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    _load();
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile & settings', style: TextStyle(fontWeight: FontWeight.bold))),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        FutureBuilder<Map<String, String>>(future: AuthService.profile(), builder: (context, snap) {
          final data = snap.data ?? {};
          final photo = data['photo'] ?? '';
          final fallback = data['name'] ?? widget.user.displayName;
          final name = fallback.isEmpty ? widget.user.email : fallback;
          return Card(child: Padding(padding: const EdgeInsets.all(18), child: Row(children: [
            CircleAvatar(radius: 32, backgroundImage: photo.startsWith('http') ? NetworkImage(photo) : null, child: _profileImage(photo) != null ? null : Text(name[0].toUpperCase(), style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold))),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)), Text(widget.user.email, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)), if ((data['phone'] ?? '').isNotEmpty) Text(data['phone']!, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12))])),
            IconButton(onPressed: _edit, icon: const Icon(Icons.edit_outlined)),
          ])));
        }),
        const SizedBox(height: 14),
        Card(child: SwitchListTile(value: widget.darkMode, onChanged: widget.onThemeChanged, secondary: const Icon(Icons.dark_mode_outlined), title: const Text('Dark theme'), subtitle: const Text('Switch between light and dark appearance'))),
        const SizedBox(height: 14),
        const Text('APP FEATURES', style: TextStyle(fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.bold)),
        const _InfoTile(icon: Icons.verified_outlined, title: 'Official recruitment sources', subtitle: 'Job notices link to public recruitment websites. Always check the original notification.'),
        const _InfoTile(icon: Icons.sync, title: 'Automatic updates', subtitle: 'The public feed is refreshed by a scheduled background scan every six hours.'),
        const _InfoTile(icon: Icons.search, title: 'Search and categories', subtitle: 'Find notices by exam, department and recruitment category.'),
        const _InfoTile(icon: Icons.bookmark_outline, title: 'Saved jobs', subtitle: 'Save notices locally on this device for quick access.'),
        const _InfoTile(icon: Icons.picture_as_pdf_outlined, title: 'Official notification links', subtitle: 'Open the original notice or recruitment portal before applying.'),
        const _InfoTile(icon: Icons.info_outline, title: 'About this app', subtitle: 'Sarkari Jobs is an independent information app. It is not affiliated with any government department, does not submit applications and does not guarantee recruitment or selection.'),
        const _InfoTile(icon: Icons.privacy_tip_outlined, title: 'Privacy & terms', subtitle: 'Firebase handles account authentication. Profile phone and photo URL are stored locally on this device. Never share your password.'),
        const SizedBox(height: 14),
        OutlinedButton.icon(onPressed: widget.onSignOut, icon: const Icon(Icons.logout), label: const Text('Sign out')),
        const SizedBox(height: 20),
        Center(child: Text('Sarkari Jobs • Independent information service', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 11))),
      ]),
    );
  }
}

ImageProvider? _profileImage(String path) {
  if (path.startsWith('http://') || path.startsWith('https://')) return NetworkImage(path);
  if (path.isNotEmpty && File(path).existsSync()) return FileImage(File(path));
  return null;
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _InfoTile({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white, elevation: 0,
    child: ListTile(
      leading: CircleAvatar(backgroundColor: const Color(0xFFEAF0F8), child: Icon(icon, color: ink)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle),
    ),
  );
}

class _MessageState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String action;
  final Future<void> Function() onAction;
  const _MessageState({required this.icon, required this.title, required this.message, required this.action, required this.onAction});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 42, color: muted),
        const SizedBox(height: 12),
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: ink)),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center, style: const TextStyle(color: muted)),
        const SizedBox(height: 14),
        FilledButton(onPressed: onAction, child: Text(action)),
      ]),
    ),
  );
}
