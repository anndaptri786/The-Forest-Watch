/// Kunci cache yang dipakai lintas fitur.
///
/// Sengaja berupa string biasa agar lapisan core tidak bergantung pada model
/// fitur. Format: `<jenis>:<scope>` agar mudah dipindai dan dihapus.
abstract final class CacheKeys {
  static const String hotspotListAll = 'list:hotspot:all';
  static const String dashboardSummary = 'summary:dashboard';
  static const String rangerProfile = 'profile:ranger';
  static const String rangerDirectory = 'list:ranger:directory';

  static String hotspotList(String? risk) =>
      'list:hotspot:${risk == null ? 'all' : risk.toUpperCase()}';
  static String hotspotDetail(String id) => 'detail:hotspot:$id';

  static const String dispatchListAll = 'list:dispatch:all';
  static String dispatchList(String? rangerId) =>
      'list:dispatch:${rangerId ?? 'all'}';
  static String dispatchDetail(String id) => 'detail:dispatch:$id';

  static const String sensorListAll = 'list:sensor:all';
  static String sensorDetail(String id) => 'detail:sensor:$id';
  static String sensorReadings(String id) => 'readings:sensor:$id';

  static String prediction(String hotspotId) => 'prediction:hotspot:$hotspotId';

  static const String seedVersion = 'seed_version';
}
