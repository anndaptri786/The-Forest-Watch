import 'package:flutter_test/flutter_test.dart';

import 'package:forest_watch/features/reporting/domain/report_draft.dart';

void main() {
  group('Wire format enum', () {
    test('urgency & water access sesuai kontrak backend', () {
      expect(UrgencyStatus.terkendali.wireName, 'TERKENDALI');
      expect(UrgencyStatus.butuhBantuan.wireName, 'BUTUH_BANTUAN');
      expect(UrgencyStatus.daruratEvakuasi.wireName, 'DARURAT_EVAKUASI');
      expect(WaterAccess.near.wireName, 'NEAR');
      expect(WaterAccess.medium.wireName, 'MEDIUM');
      expect(WaterAccess.far.wireName, 'FAR');
    });

    test('label Bahasa Indonesia', () {
      expect(UrgencyStatus.daruratEvakuasi.label, 'Darurat Evakuasi');
      expect(WaterAccess.medium.label, 'Sedang');
    });
  });

  group('ReportDraft', () {
    test('toJson snake_case + enum SCREAMING_SNAKE', () {
      final draft = ReportDraft(
        clientId: 'client-1',
        latitude: -2.5,
        longitude: 111.45,
        urgencyStatus: UrgencyStatus.daruratEvakuasi,
        description: 'Asap tebal terlihat dari posko.',
        gpsAccuracyM: 5,
        waterAccess: WaterAccess.near,
      );

      final json = draft.toJson();
      expect(json['client_id'], 'client-1');
      expect(json['urgency_status'], 'DARURAT_EVAKUASI');
      expect(json['water_access'], 'NEAR');
      expect(json['gps_accuracy_m'], 5);
      expect(json['hotspot_id'], isNull);
    });

    test('round-trip fromJson(toJson) mempertahankan nilai', () {
      final draft = ReportDraft(
        clientId: 'client-2',
        latitude: -2.53421,
        longitude: 111.45231,
        urgencyStatus: UrgencyStatus.butuhBantuan,
        description: 'Api kecil di semak belukar.',
        hotspotId: 'HS-20261020-0090',
        estimatedAreaM2: 150,
        vegetationType: 'Semak',
        windDirection: 'ke timur laut',
        waterAccess: WaterAccess.far,
      );

      final restored = ReportDraft.fromJson(draft.toJson());
      expect(restored.clientId, draft.clientId);
      expect(restored.urgencyStatus, UrgencyStatus.butuhBantuan);
      expect(restored.hotspotId, 'HS-20261020-0090');
      expect(restored.estimatedAreaM2, 150);
      expect(restored.waterAccess, WaterAccess.far);
    });
  });
}
