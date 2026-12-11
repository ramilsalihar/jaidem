class ProjectModel {
  final int id;
  final String title;
  final String text;
  final List<String> images;
  final int priority;
  final DateTime dateCreated;
  final int interestedCount;
  final String titleKg, titleEn, textKg, textEn;
  final String contactName,
      contactPhone,
      contactEmail,
      contactAddress,
      contactUrl;
  final List<ProjectTeamMember> team;
  final List<ProjectEntry> initiatives, news;

  const ProjectModel({
    required this.id,
    required this.title,
    required this.text,
    required this.images,
    required this.priority,
    required this.dateCreated,
    required this.interestedCount,
    this.titleKg = '',
    this.titleEn = '',
    this.textKg = '',
    this.textEn = '',
    this.contactName = '',
    this.contactPhone = '',
    this.contactEmail = '',
    this.contactAddress = '',
    this.contactUrl = '',
    this.team = const [],
    this.initiatives = const [],
    this.news = const [],
  });

  factory ProjectModel.fromJson(Map<String, dynamic> json) {
    return ProjectModel(
      id: json['id'] as int,
      title: json['title'] as String? ?? '',
      text: json['text'] as String? ?? '',
      images: (json['images'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      priority: json['priority'] as int? ?? 0,
      dateCreated: DateTime.parse(json['dateCreated'] as String),
      interestedCount: json['interested_count'] as int? ?? 0,
      titleKg: json['titleKg'] as String? ?? '',
      titleEn: json['titleEn'] as String? ?? '',
      textKg: json['textKg'] as String? ?? '',
      textEn: json['textEn'] as String? ?? '',
      contactName: json['contact_name'] as String? ?? '',
      contactPhone: json['contact_phone'] as String? ?? '',
      contactEmail: json['contact_email'] as String? ?? '',
      contactAddress: json['contact_address'] as String? ?? '',
      contactUrl: json['contact_url'] as String? ?? '',
      team: (json['team'] as List? ?? [])
          .map((e) => ProjectTeamMember.fromJson(e))
          .toList(),
      initiatives: (json['initiatives'] as List? ?? [])
          .map((e) => ProjectEntry.fromJson(e))
          .toList(),
      news: (json['news'] as List? ?? [])
          .map((e) => ProjectEntry.fromJson(e))
          .toList(),
    );
  }

  String localizedTitle(String language) =>
      localizedProjectText(language, title, titleKg, titleEn);
  String localizedText(String language) =>
      localizedProjectText(language, text, textKg, textEn);
}

String localizedProjectText(
    String language, String fallback, String ky, String en) {
  final translated =
      switch (language) { 'ky' => ky, 'en' => en, _ => fallback };
  return translated.trim().isNotEmpty ? translated : fallback;
}

class ProjectTeamMember {
  final String name, role, bio, photo;
  const ProjectTeamMember(
      {required this.name,
      required this.role,
      required this.bio,
      required this.photo});
  factory ProjectTeamMember.fromJson(Map<String, dynamic> json) =>
      ProjectTeamMember(
        name: json['name'] as String? ?? '',
        role: json['role'] as String? ?? '',
        bio: json['bio'] as String? ?? '',
        photo: json['photo'] as String? ?? '',
      );
}

class ProjectEntry {
  final int id;
  final String title, titleKg, titleEn, text, textKg, textEn, image;
  final DateTime? dateCreated;
  const ProjectEntry(
      {required this.id,
      required this.title,
      required this.titleKg,
      required this.titleEn,
      required this.text,
      required this.textKg,
      required this.textEn,
      required this.image,
      this.dateCreated});
  factory ProjectEntry.fromJson(Map<String, dynamic> json) => ProjectEntry(
        id: json['id'] as int,
        title: json['title'] as String? ?? '',
        titleKg: json['titleKg'] as String? ?? '',
        titleEn: json['titleEn'] as String? ?? '',
        text: json['text'] as String? ?? '',
        textKg: json['textKg'] as String? ?? '',
        textEn: json['textEn'] as String? ?? '',
        image: json['image'] as String? ?? '',
        dateCreated: DateTime.tryParse(json['dateCreated'] as String? ?? ''),
      );
  String localizedTitle(String language) =>
      localizedProjectText(language, title, titleKg, titleEn);
  String localizedText(String language) =>
      localizedProjectText(language, text, textKg, textEn);
}
