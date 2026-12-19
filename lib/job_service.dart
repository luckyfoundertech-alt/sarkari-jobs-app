import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class JobService {
  static const feedUrl =
      'https://raw.githubusercontent.com/luckyfoundertech-alt/sarkari-jobs-app/main/data/jobs.json';
  static const _savedKey = 'saved_job_ids_v1';

  static Future<List<Job>> fetchJobs() async {
    final response = await http.get(
      Uri.parse(feedUrl),
      headers: {'Cache-Control': 'no-cache', 'Pragma': 'no-cache'},
    ).timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw Exception('Official job feed unavailable (HTTP ${response.statusCode}).');
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic> || decoded['jobs'] is! List) {
      throw const FormatException('Job feed format is invalid.');
    }
    return (decoded['jobs'] as List)
        .whereType<Map<String, dynamic>>()
        .map(Job.fromJson)
        .where((job) => job.isOfficialSource && job.title.isNotEmpty)
        .toList();
  }

  static Future<Set<String>> loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_savedKey) ?? <String>[]).toSet();
  }

  static Future<void> saveSaved(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_savedKey, ids.toList());
  }
}
