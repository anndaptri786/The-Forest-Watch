import 'package:flutter_test/flutter_test.dart';
import 'package:forest_watch/features/home/domain/dashboard_summary.dart';
import 'package:forest_watch/features/home/domain/hotspot.dart';

void main() {
  test('Hotspot.fromJson memetakan snake_case, enum risiko, dan waktu UTC', () {
    final hotspot = Hotspot.fromJson(const {
      'hotspot_id': 'HS-20261020-0089',
      'latitude': -2.53421,
      'longitude': 111.45231,
      'brightness': 358.4,
      'confidence': 85,
      'satellite_source': 'VIIRS-SNPP',
      'acquired_at': '2026-10-20T10:15:00Z',
      'is_inside_geofence': true,
      'conservation_area': 'Taman Nasional Sebangau',
      'risk_level': 'CRITICAL',
      'action_required': 'IMMEDIATE_GROUND_CHECK',
      'alert_dispatched': true,
      'created_at': '2026-10-20T10:16:02Z',
      'external_id': 'VIIRS-SNPP-20261020T1015-00089',
    });

    expect(hotspot.hotspotId, 'HS-20261020-0089');
    expect(hotspot.riskLevel, RiskLevel.critical);
    expect(hotspot.isInsideGeofence, isTrue);
    expect(hotspot.conservationArea, 'Taman Nasional Sebangau');
    expect(hotspot.acquiredAt.isUtc, isTrue);
    expect(hotspot.acquiredAt, DateTime.utc(2026, 10, 20, 10, 15));
  });

  test('Hotspot.fromJson menangani hotspot di luar kawasan tanpa area', () {
    final hotspot = Hotspot.fromJson(const {
      'hotspot_id': 'HS-20261020-0099',
      'latitude': -1.1,
      'longitude': 110.2,
      'brightness': 310.0,
      'confidence': 55,
      'satellite_source': 'MODIS',
      'acquired_at': '2026-10-20T08:00:00Z',
      'is_inside_geofence': false,
      'conservation_area': null,
      'risk_level': 'LOW',
      'action_required': 'LOG_ONLY',
      'alert_dispatched': false,
      'created_at': '2026-10-20T08:05:00Z',
    });

    expect(hotspot.riskLevel, RiskLevel.low);
    expect(hotspot.conservationArea, isNull);
    expect(hotspot.externalId, isNull);
  });

  test('DashboardSummary.fromJson memetakan angka ringkasan', () {
    final summary = DashboardSummary.fromJson(const {
      'total_hotspots': 12,
      'critical_alerts': 5,
      'warning_alerts': 3,
      'low_monitoring': 4,
      'total_reports': 2,
      'reports_today': 2,
      'active_rangers': 1,
      'pending_ground_checks': 3,
      'last_updated': '2026-10-20T14:37:41Z',
    });

    expect(summary.totalHotspots, 12);
    expect(summary.criticalAlerts, 5);
    expect(summary.pendingGroundChecks, 3);
    expect(summary.lastUpdated, DateTime.utc(2026, 10, 20, 14, 37, 41));
  });
}
