import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_colors.dart';
import '../../home/domain/hotspot.dart';
import '../domain/spread_prediction.dart';

/// Peta overlay polygon prediksi sebaran api (Flutter Map).
///
/// Basemap default OpenStreetMap; pengguna dapat beralih ke citra satelit
/// Esri World Imagery tanpa API key. Tile tetap butuh koneksi internet.
class SpreadMap extends StatefulWidget {
  const SpreadMap({
    super.key,
    required this.hotspot,
    required this.prediction,
    required this.selectedMinutes,
    this.height = 220,
  });

  final Hotspot hotspot;
  final SpreadPrediction prediction;
  final int selectedMinutes;
  final double height;

  @override
  State<SpreadMap> createState() => _SpreadMapState();
}

class _SpreadMapState extends State<SpreadMap> {
  bool _satellite = false;

  static const String _osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String _esriTileUrl =
      'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';

  @override
  Widget build(BuildContext context) {
    final selected = widget.prediction.horizons
        .where((horizon) => horizon.minutes == widget.selectedMinutes)
        .toList();
    final focus = selected.isEmpty ? widget.prediction.horizons : selected;
    final allPoints = <LatLng>[
      LatLng(widget.hotspot.latitude, widget.hotspot.longitude),
      for (final horizon in focus)
        for (final point in horizon.points)
          LatLng(point.latitude, point.longitude),
    ];
    final center = LatLng(widget.hotspot.latitude, widget.hotspot.longitude);
    final hasPolygon = allPoints.length > 1;
    final theme = Theme.of(context);
    final p = context.palette;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: widget.height,
        child: Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: center,
                initialZoom: 12,
                backgroundColor: p.surfaceAlt,
                initialCameraFit: hasPolygon
                    ? CameraFit.bounds(
                        bounds: LatLngBounds.fromPoints(allPoints),
                        padding: const EdgeInsets.all(28),
                      )
                    : null,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                TileLayer(
                  key: ValueKey(_satellite ? 'esri' : 'osm'),
                  urlTemplate: _satellite ? _esriTileUrl : _osmTileUrl,
                  userAgentPackageName: 'id.forestwatch.forest_watch',
                ),
                PolygonLayer(
                  polygons: [
                    for (final horizon in widget.prediction.horizons)
                      if (horizon.minutes <= widget.selectedMinutes &&
                          horizon.points.length > 2)
                        Polygon(
                          points: [
                            for (final point in horizon.points)
                              LatLng(point.latitude, point.longitude),
                          ],
                          color: _fillColor(
                            horizon.minutes == widget.selectedMinutes,
                            p,
                          ),
                          borderColor: _borderColor(
                            horizon.minutes == widget.selectedMinutes,
                            p,
                          ),
                          borderStrokeWidth:
                              horizon.minutes == widget.selectedMinutes
                              ? 2.2
                              : 1,
                        ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: center,
                      width: 38,
                      height: 38,
                      child: Container(
                        decoration: BoxDecoration(
                          color: p.critFill,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: p.critFill.withValues(alpha: 0.30),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.local_fire_department,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              right: 8,
              top: 8,
              child: _LayerToggle(
                satellite: _satellite,
                onChanged: (value) => setState(() => _satellite = value),
              ),
            ),
            Positioned(
              left: 6,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: p.surface.withValues(alpha: 0.86),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _satellite
                      ? '© Esri, Maxar, Earthstar Geographics'
                      : '© OpenStreetMap contributors',
                  style: theme.textTheme.labelSmall?.copyWith(fontSize: 9),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _fillColor(bool selected, AppPalette p) => selected
      ? p.critFill.withValues(alpha: 0.32)
      : p.warnFill.withValues(alpha: 0.14);

  Color _borderColor(bool selected, AppPalette p) =>
      selected ? p.critFill : p.warnFill.withValues(alpha: 0.65);
}

/// Pil kecil untuk memilih basemap: peta jalan OSM atau satelit Esri.
class _LayerToggle extends StatelessWidget {
  const _LayerToggle({required this.satellite, required this.onChanged});

  final bool satellite;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.sep),
        boxShadow: [
          if (!p.isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _segment(context, label: 'Peta', satellite: false, p: p),
          _segment(context, label: 'Satelit', satellite: true, p: p),
        ],
      ),
    );
  }

  Widget _segment(
    BuildContext context, {
    required String label,
    required bool satellite,
    required AppPalette p,
  }) {
    final active = this.satellite == satellite;
    return Semantics(
      button: true,
      selected: active,
      label: satellite ? 'Tampilkan citra satelit' : 'Tampilkan peta jalan',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: active ? null : () => onChanged(satellite),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: active ? p.brandSoft : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: active ? p.brandText : p.secondary,
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
