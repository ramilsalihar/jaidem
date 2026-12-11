import 'package:flutter_test/flutter_test.dart';
import 'package:jaidem/core/data/models/jaidem/person_extension.dart';
import 'package:jaidem/core/data/models/jaidem/person_model.dart';
import 'package:jaidem/core/data/models/jaidem/details/membership_level.dart';

void main() {
  final profile = <String, dynamic>{
    'id': 1,
    'date_created': '2026-01-01T00:00:00Z',
    'age': 18,
    'login': 'member@example.com',
    'course_year': 1,
    'is_active': true,
    'activity': 0,
    'visit': 0,
    'progress': 0,
    'block': false,
  };
  test('reads an assigned level but never submits it from the member editor',
      () {
    final member = PersonModel.fromJson({
      ...profile,
      'membership_level': 'tirek',
      'benefitFromJaidem': 'Learning',
      'vkladToJaidem': 'Volunteering',
      'helpToJaidemchiler': 'Mentoring',
      'helpToKyrgyzstan': 'Education',
      'openTo': 'Legacy text',
      'whatINeed': 'Legacy text',
      'inWhatIcanHelp': 'Legacy text'
    });
    expect(member.membershipLevel, MembershipLevel.tirek);
    final data = member
        .copyWith(benefitFromJaidem: '', helpToKyrgyzstan: 'Community project')
        .toJson();
    expect(data['benefitFromJaidem'], '');
    expect(data['vkladToJaidem'], 'Volunteering');
    expect(data['helpToJaidemchiler'], 'Mentoring');
    expect(data['helpToKyrgyzstan'], 'Community project');
    for (final key in [
      'membership_level',
      'openTo',
      'whatINeed',
      'inWhatIcanHelp'
    ]) {
      expect(data.containsKey(key), isFalse);
    }
  });
  test('does not infer a membership level for existing profiles', () {
    expect(PersonModel.fromJson(profile).membershipLevel, isNull);
    expect(
        PersonModel.fromJson({...profile, 'membership_level': 'unknown'})
            .membershipLevel,
        isNull);
  });
}
