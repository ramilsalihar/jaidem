enum MembershipLevel {
  jaidemchi,
  tirek,
  kuruuchu;

  String get localizationKey => 'membership_$name';

  static MembershipLevel? fromCode(String? code) => switch (code) {
        'jaidemchi' => jaidemchi,
        'tirek' => tirek,
        'kuruuchu' => kuruuchu,
        _ => null,
      };
}
