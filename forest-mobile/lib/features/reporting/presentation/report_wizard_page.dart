import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/camera/camera_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/location/location_service.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/clean_ui.dart';
import '../../../core/utils/formatters.dart';
import '../domain/report_draft.dart';
import '../domain/report_result.dart';
import 'report_wizard_controller.dart';

extension on UrgencyStatus {
  Color color(BuildContext context) => switch (this) {
        UrgencyStatus.terkendali => context.palette.okText,
        UrgencyStatus.butuhBantuan => context.palette.warnText,
        UrgencyStatus.daruratEvakuasi => context.palette.critText,
      };

  Color softColor(BuildContext context) => switch (this) {
        UrgencyStatus.terkendali => context.palette.okSoft,
        UrgencyStatus.butuhBantuan => context.palette.warnSoft,
        UrgencyStatus.daruratEvakuasi => context.palette.critSoft,
      };
}

/// Wizard 3 langkah pelaporan ground-check (PRD F-04).
class ReportWizardPage extends ConsumerStatefulWidget {
  const ReportWizardPage({super.key, this.hotspotId});

  /// ID hotspot bila wizard dibuka dari halaman detail insiden.
  final String? hotspotId;

  @override
  ConsumerState<ReportWizardPage> createState() => _ReportWizardPageState();
}

class _ReportWizardPageState extends ConsumerState<ReportWizardPage> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _areaController = TextEditingController();
  final _vegetationController = TextEditingController();
  final _windController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(reportWizardProvider.notifier)
          .init(hotspotId: widget.hotspotId);
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _areaController.dispose();
    _vegetationController.dispose();
    _windController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(reportWizardProvider);

    final p = context.palette;
    return Scaffold(
      body: Column(
        children: [
          const CleanHero(
            kind: CleanHeroKind.plain,
            height: 116,
            showBack: true,
            title: 'Laporan Ground-Check',
            titleSize: 20,
          ),
          LinearProgressIndicator(
            value: state.result != null ? 1 : (state.step + 1) / 3,
            minHeight: 3,
            backgroundColor: p.sep,
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: switch (state.step) {
                0 => _buildLocationStep(context, state),
                1 => _buildDetailsStep(context, state),
                _ => _buildConfirmStep(context, state),
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(context, state),
    );
  }

  Widget _buildLocationStep(BuildContext context, ReportWizardState state) {
    final notifier = ref.read(reportWizardProvider.notifier);
    final theme = Theme.of(context);
    final p = context.palette;
    return KeyedSubtree(
      key: const ValueKey(0),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
          Text(
            'Langkah 1 dari 3',
            style: theme.textTheme.labelMedium
                ?.copyWith(color: p.brandText),
          ),
          const SizedBox(height: 4),
          Text(
            'Lokasi Kejadian',
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'Koordinat diambil otomatis dari GPS perangkat. Pastikan Anda '
            'berada di titik kejadian sebelum melanjutkan.',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          if (state.fixingLocation)
            const _StatusCard(
              icon: Icons.gps_fixed,
              title: 'Mengambil lokasi GPS...',
              subtitle: 'Mohon tunggu, proses ini dapat memakan beberapa detik.',
              showSpinner: true,
            )
          else if (state.locationError != null)
            _StatusCard(
              icon: Icons.location_off_outlined,
              title: 'Lokasi belum tersedia',
              subtitle: state.locationError!,
              action: OutlinedButton.icon(
                onPressed: notifier.refreshLocation,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              ),
            )
          else if (state.location != null)
            _LocationCard(
              point: state.location!,
              onRefresh: notifier.refreshLocation,
            ),
          if (state.hotspotId != null) ...[
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.local_fire_department_outlined),
                title: const Text('Hotspot terkait'),
                subtitle: Text(state.hotspotId!),
                trailing: IconButton(
                  tooltip: 'Lepaskan hotspot',
                  onPressed: notifier.clearHotspot,
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailsStep(BuildContext context, ReportWizardState state) {
    final notifier = ref.read(reportWizardProvider.notifier);
    final theme = Theme.of(context);
    final p = context.palette;
    return KeyedSubtree(
      key: const ValueKey(1),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          children: [
            Text(
              'Langkah 2 dari 3',
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: p.brandText),
            ),
            const SizedBox(height: 4),
            Text(
              'Deskripsi Lapangan',
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              maxLines: 4,
              textInputAction: TextInputAction.newline,
              decoration: const InputDecoration(
                labelText: 'Deskripsi *',
                hintText: 'Contoh: asap tebal terlihat dari posko, api membakar '
                    'semak di tepi sungai.',
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if ((value?.trim().length ?? 0) < 10) {
                  return 'Deskripsi minimal 10 karakter.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _areaController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Estimasi luas (m²)',
                      hintText: 'opsional',
                    ),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return null;
                      final parsed = double.tryParse(text);
                      if (parsed == null || parsed <= 0) {
                        return 'Angka tidak valid.';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _vegetationController,
                    decoration: const InputDecoration(
                      labelText: 'Vegetasi',
                      hintText: 'opsional',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _windController,
              decoration: const InputDecoration(
                labelText: 'Arah angin',
                hintText: 'Contoh: ke timur laut (opsional)',
              ),
            ),
            const SizedBox(height: 20),
            Text('Akses Air', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final access in WaterAccess.values)
                  ChoiceChip(
                    label: Text(access.label),
                    selected: state.waterAccess == access,
                    onSelected: (_) => notifier.setWaterAccess(access),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Status Urgensi *', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final urgency in UrgencyStatus.values) ...[
              _UrgencyTile(
                urgency: urgency,
                selected: state.urgencyStatus == urgency,
                onTap: () => notifier.setUrgency(urgency),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildConfirmStep(BuildContext context, ReportWizardState state) {
    final theme = Theme.of(context);
    final p = context.palette;
    final location = state.location;
    final result = state.result;
    return KeyedSubtree(
      key: const ValueKey(2),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
          Text(
            'Langkah 3 dari 3',
            style: theme.textTheme.labelMedium
                ?.copyWith(color: p.brandText),
          ),
          const SizedBox(height: 4),
          Text(
            'Konfirmasi Laporan',
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'Periksa kembali data sebelum mengirim ke pusdalops.',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          if (result != null)
            _ResultCard(result: result)
          else if (state.queued)
            _QueuedCard(clientId: state.clientId)
          else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _SummaryRow(
                      label: 'Lokasi',
                      value: location == null
                          ? '-'
                          : AppFormatters.coordinate(
                              location.latitude,
                              location.longitude,
                            ),
                    ),
                    if (location != null)
                      _SummaryRow(
                        label: 'Akurasi GPS',
                        value: '±${location.accuracyM.toStringAsFixed(0)} m',
                      ),
                    _SummaryRow(
                      label: 'Hotspot terkait',
                      value: state.hotspotId ?? 'Tidak terhubung',
                    ),
                    _SummaryRow(
                      label: 'Status urgensi',
                      value: state.urgencyStatus?.label ?? '-',
                    ),
                    _SummaryRow(label: 'Deskripsi', value: state.description),
                    _SummaryRow(
                      label: 'Estimasi luas',
                      value: state.estimatedAreaM2 == null
                          ? '-'
                          : '${state.estimatedAreaM2!.toStringAsFixed(0)} m²',
                    ),
                    _SummaryRow(
                      label: 'Vegetasi',
                      value: state.vegetationType.isEmpty
                          ? '-'
                          : state.vegetationType,
                    ),
                    _SummaryRow(
                      label: 'Arah angin',
                      value: state.windDirection.isEmpty
                          ? '-'
                          : state.windDirection,
                    ),
                    _SummaryRow(
                      label: 'Akses air',
                      value: state.waterAccess?.label ?? '-',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _buildPhotoSection(context, state),
            if (state.submitError != null) ...[
              const SizedBox(height: 12),
              Card(
                color: p.critSoft,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: p.critText),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          state.submitError!,
                          style: TextStyle(
                            color: p.critText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _addPhoto() async {
    final notifier = ref.read(reportWizardProvider.notifier);
    final state = ref.read(reportWizardProvider);
    if (state.photoPaths.length >= ReportWizardController.maxPhotos) return;
    final location = state.location;
    if (location == null) {
      _showMessage('Lokasi GPS belum tersedia.');
      return;
    }
    String? path;
    try {
      if (AppConfig.fakeCamera) {
        path = await ref.read(photoCaptureServiceProvider).fakeCapture(
              capturedAt: DateTime.now(),
              latitude: location.latitude,
              longitude: location.longitude,
            );
      } else {
        path = await context.push<String>(AppRoutes.reportCamera);
      }
    } catch (_) {
      if (mounted) _showMessage('Gagal menyiapkan foto. Coba lagi.');
      return;
    }
    if (path != null) notifier.addPhoto(path);
  }

  Widget _buildPhotoSection(BuildContext context, ReportWizardState state) {
    final theme = Theme.of(context);
    final notifier = ref.read(reportWizardProvider.notifier);
    final full = state.photoPaths.length >= ReportWizardController.maxPhotos;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Foto Bukti *', style: theme.textTheme.titleMedium),
                const Spacer(),
                Text(
                  '${state.photoPaths.length}/${ReportWizardController.maxPhotos}',
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (state.photoPaths.isEmpty)
              Text(
                'Belum ada foto. Ambil foto bukti lapangan — watermark waktu, '
                'tanggal, dan koordinat dibakar otomatis ke dalam foto.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              )
            else
              SizedBox(
                height: 84,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: state.photoPaths.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) => _PhotoThumb(
                    path: state.photoPaths[index],
                    onDelete: () => notifier.removePhoto(index),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                onPressed: full ? null : _addPhoto,
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(full ? 'Maksimal 5 foto' : 'Ambil Foto'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, ReportWizardState state) {
    final notifier = ref.read(reportWizardProvider.notifier);
    final p = context.palette;
    Widget wrap(Widget child) => Container(
          decoration: BoxDecoration(
            color: p.pageBg,
            border: Border(top: BorderSide(color: p.sep)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: child,
            ),
          ),
        );
    if (state.result != null || state.queued) {
      return wrap(
        FilledButton(
          onPressed: () => context.go(AppRoutes.home),
          child: const Text('Selesai'),
        ),
      );
    }
    return wrap(
      Row(
          children: [
            if (state.step > 0) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed:
                      state.submitting ? null : () => notifier.goToStep(state.step - 1),
                  child: const Text('Kembali'),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: state.submitting ? null : () => _primaryAction(state),
                child: state.submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(state.step == 2 ? 'Kirim Laporan' : 'Lanjut'),
              ),
            ),
          ],
      ),
    );
  }

  void _primaryAction(ReportWizardState state) {
    final notifier = ref.read(reportWizardProvider.notifier);
    switch (state.step) {
      case 0:
        final error = notifier.validateLocationStep();
        if (error != null) {
          _showMessage(error);
          return;
        }
        notifier.goToStep(1);
      case 1:
        if (!(_formKey.currentState?.validate() ?? false)) return;
        final urgency = state.urgencyStatus;
        if (urgency == null) {
          _showMessage('Pilih status urgensi lapangan.');
          return;
        }
        notifier.commitDetails(
          description: _descriptionController.text.trim(),
          urgencyStatus: urgency,
          estimatedAreaM2: double.tryParse(_areaController.text.trim()),
          vegetationType: _vegetationController.text.trim(),
          windDirection: _windController.text.trim(),
          waterAccess: state.waterAccess,
        );
        notifier.goToStep(2);
      default:
        notifier.submit();
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
    this.showSpinner = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;
  final bool showSpinner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            showSpinner
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  if (action != null) ...[const SizedBox(height: 8), action!],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.point, required this.onRefresh});

  final GeoPoint point;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.my_location, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text('Titik GPS terdeteksi', style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              AppFormatters.coordinate(point.latitude, point.longitude),
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: const Icon(Icons.straighten, size: 16),
                  label: Text('Akurasi ±${point.accuracyM.toStringAsFixed(0)} m'),
                ),
                Chip(
                  avatar: const Icon(Icons.schedule, size: 16),
                  label: Text('Pukul ${AppFormatters.timeId(point.capturedAt)}'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Perbarui Lokasi'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UrgencyTile extends StatelessWidget {
  const _UrgencyTile({
    required this.urgency,
    required this.selected,
    required this.onTap,
  });

  final UrgencyStatus urgency;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final color = urgency.color(context);
    final soft = urgency.softColor(context);
    return Material(
      color: selected ? soft : p.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? color.withValues(alpha: 0.55) : p.sep,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? color : p.tertiary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      urgency.label,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: selected ? color : p.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      urgency.description,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result});

  final ReportResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final color = p.okText;
    return Card(
      color: p.okSoft,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.check_circle, color: color, size: 32),
                const SizedBox(width: 8),
                Text(
                  'Laporan terkirim',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _SummaryRow(label: 'ID laporan', value: result.reportId),
            _SummaryRow(label: 'Status', value: result.status),
            _SummaryRow(
              label: 'Tersinkron',
              value: AppFormatters.dateTimeId(result.syncedAt),
            ),
          ],
        ),
      ),
    );
  }
}

class _QueuedCard extends StatelessWidget {
  const _QueuedCard({required this.clientId});

  final String clientId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final color = p.warnText;
    return Card(
      color: p.warnSoft,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.cloud_upload_outlined, color: color, size: 32),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Laporan tersimpan',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Laporan aman tersimpan di perangkat dan akan dikirim otomatis '
              'saat koneksi internet tersedia. Anda dapat memantau statusnya '
              'di Riwayat Laporan.',
              style: theme.textTheme.bodyMedium?.copyWith(color: p.text),
            ),
            const SizedBox(height: 12),
            _SummaryRow(
              label: 'ID klien',
              value: clientId.length > 8
                  ? clientId.substring(0, 8).toUpperCase()
                  : clientId.toUpperCase(),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => context.push(AppRoutes.reportsHistory),
                icon: const Icon(Icons.history),
                label: const Text('Lihat Riwayat Laporan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({required this.path, required this.onDelete});

  final String path;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(
            File(path),
            width: 84,
            height: 84,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              width: 84,
              height: 84,
              color: context.palette.surfaceAlt,
              child: Icon(
                Icons.broken_image_outlined,
                color: context.palette.tertiary,
              ),
            ),
          ),
        ),
        Positioned(
          top: -6,
          right: -6,
          child: GestureDetector(
            onTap: onDelete,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: context.palette.critFill,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
