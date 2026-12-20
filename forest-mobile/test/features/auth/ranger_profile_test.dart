import 'package:flutter_test/flutter_test.dart';

import 'package:forest_watch/features/auth/domain/ranger_profile.dart';

void main() {
  group('RangerProfile.fromJson', () {
    test('membaca kontrak snake_case dari backend', () {
      final profile = RangerProfile.fromJson(const {
        'ranger_id': 'RNG-042-KALBAR',
        'badge_id': 'RNG-042-KALBAR',
        'full_name': 'Budi Santoso',
        'squad_number': 'REGU-ALPHA-02',
        'base_camp': 'Posko Sebangau Selatan',
        'role': 'ranger',
      });

      expect(profile.rangerId, 'RNG-042-KALBAR');
      expect(profile.fullName, 'Budi Santoso');
      expect(profile.squadNumber, 'REGU-ALPHA-02');
      expect(profile.baseCamp, 'Posko Sebangau Selatan');
      expect(profile.role, 'ranger');
    });

    test('toJson kembali memakai snake_case', () {
      const profile = RangerProfile(
        rangerId: 'RNG-017-KALBAR',
        badgeId: 'RNG-017-KALBAR',
        fullName: 'Sari Wulandari',
        squadNumber: 'REGU-BRAVO-01',
        baseCamp: 'Posko Bukit Raya',
        role: 'ranger',
      );

      expect(profile.toJson()['full_name'], 'Sari Wulandari');
      expect(profile.toJson()['base_camp'], 'Posko Bukit Raya');
    });
  });
}
