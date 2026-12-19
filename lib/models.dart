class Job {
  final String id;
  final String title;
  final String organization;
  final String category;
  final String qualification;
  final String location;
  final String lastDate;
  final String vacancies;
  final String salary;
  final String description;
  final String applyUrl;
  final String notificationUrl;
  final String ageLimit;
  final String fee;
  final String status;
  final String sourceName;
  final String officialUrl;
  final bool isOfficialSource;
  final int verifiedFields;
  final String extractionType;
  final String noticeDate;

  const Job({
    required this.id,
    required this.title,
    required this.organization,
    required this.category,
    required this.qualification,
    required this.location,
    required this.lastDate,
    required this.vacancies,
    required this.salary,
    required this.description,
    required this.applyUrl,
    required this.notificationUrl,
    required this.ageLimit,
    required this.fee,
    required this.status,
    required this.sourceName,
    required this.officialUrl,
    required this.isOfficialSource,
    required this.verifiedFields,
    required this.extractionType,
    required this.noticeDate,
  });

  factory Job.fromJson(Map<String, dynamic> json) => Job(
    id: _str(json['id']),
    title: _str(json['title'], 'Untitled official notice'),
    organization: _str(json['organization']),
    category: _str(json['category'], 'Other'),
    qualification: _str(json['qualification'], 'See official notification'),
    location: _str(json['location'], 'See official notification'),
    lastDate: _str(json['lastDate'], 'Not extracted — verify PDF'),
    vacancies: _str(json['vacancies'], 'Not extracted — verify PDF'),
    salary: _str(json['salary'], 'See official notification'),
    description: _str(json['description']),
    applyUrl: _str(json['applyUrl'], ''),
    notificationUrl: _str(json['notificationUrl'], _str(json['officialUrl'])),
    ageLimit: _str(json['ageLimit'], 'See official notification'),
    fee: _str(json['fee'], 'See official notification'),
    status: _str(json['status'], 'Verify official notice'),
    sourceName: _str(json['sourceName'], _str(json['organization'])),
    officialUrl: _str(json['officialUrl']),
    isOfficialSource: json['isOfficialSource'] == true,
    verifiedFields: (json['verifiedFields'] as num?)?.toInt() ?? 0,
    extractionType: _str(json['extractionType'], 'notice_link'),
    noticeDate: _str(json['noticeDate'], 'Not extracted'),
  );

  static String _str(dynamic value, [String fallback = 'Not specified']) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }
}

const categories = ['All', 'SSC', 'UPSC', 'Railway', 'Banking', 'State Jobs', 'Central Jobs', 'Medical'];
