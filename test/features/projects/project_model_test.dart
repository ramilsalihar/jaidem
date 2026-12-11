import 'package:flutter_test/flutter_test.dart';
import 'package:jaidem/features/projects/data/models/project_model.dart';

void main() {
  test('keeps existing project responses compatible before backend rollout',
      () {
    final project = ProjectModel.fromJson({
      'id': 4,
      'title': 'Project',
      'text': 'Description',
      'dateCreated': '2026-01-01T00:00:00Z'
    });
    expect(project.team, isEmpty);
    expect(project.news, isEmpty);
    expect(project.initiatives, isEmpty);
    expect(project.contactEmail, isEmpty);
    expect(project.localizedTitle('ky'), 'Project');
  });
  test('parses the four sections and uses translation fallbacks', () {
    final project = ProjectModel.fromJson({
      'id': 4,
      'title': 'Project',
      'titleKg': 'Долбоор',
      'text': 'Description',
      'textKg': 'Маалымат',
      'dateCreated': '2026-01-01T00:00:00Z',
      'team': [
        {'name': 'Member', 'role': 'Lead'}
      ],
      'initiatives': [
        {'id': 1, 'title': 'Initiative', 'titleKg': 'Иш'}
      ],
      'news': [
        {'id': 2, 'title': 'News', 'text': 'Update'}
      ],
      'contact_email': 'project@example.com'
    });
    expect(project.localizedTitle('ky'), 'Долбоор');
    expect(project.localizedTitle('en'), 'Project');
    expect(project.localizedText('ky'), 'Маалымат');
    expect(project.team.single.role, 'Lead');
    expect(project.initiatives.single.localizedTitle('ky'), 'Иш');
    expect(project.news.single.text, 'Update');
    expect(project.contactEmail, 'project@example.com');
  });
}
