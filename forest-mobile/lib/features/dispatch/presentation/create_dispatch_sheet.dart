import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/data/hotspots_providers.dart';
import '../../home/presentation/risk_ui.dart';
import '../data/dispatch_providers.dart';

/// Formulir dispatch manual untuk admin Pusdalops.
class CreateDispatchSheet extends ConsumerStatefulWidget {
  const CreateDispatchSheet({super.key});

  @override
  ConsumerState<CreateDispatchSheet> createState() =>
      _CreateDispatchSheetState();
}

class _CreateDispatchSheetState extends ConsumerState<CreateDispatchSheet> {
  final _notesController = TextEditingController();
  String? _hotspotId;
  String? _rangerId;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_hotspotId == null) {
      setState(() => _error = 'Pilih hotspot yang akan di-ground-check.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(dispatchRepositoryProvider).create(
            hotspotId: _hotspotId!,
            rangerId: _rangerId,
            notes: _notesController.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Gagal membuat tugas dispatch.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final hotspots = ref.watch(hotspotsProvider);
    final rangers = ref.watch(dispatchRangersProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.add_task, color: p.brandText),
                const SizedBox(width: 8),
                Text(
                  'Buat Tugas Dispatch',
                  style: theme.textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Ranger akan menerima notifikasi realtime begitu tugas dibuat.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            hotspots.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => const Text('Gagal memuat daftar hotspot.'),
              data: (items) => DropdownButtonFormField<String>(
                initialValue: _hotspotId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Hotspot',
                  prefixIcon: Icon(Icons.local_fire_department_outlined),
                ),
                items: [
                  for (final hotspot in items.take(30))
                    DropdownMenuItem(
                      value: hotspot.hotspotId,
                      child: Text(
                        '${hotspot.hotspotId} • ${hotspot.riskLevel.label}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _hotspotId = value),
              ),
            ),
            const SizedBox(height: 12),
            rangers.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => const Text('Gagal memuat direktori ranger.'),
              data: (items) => DropdownButtonFormField<String>(
                initialValue: _rangerId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Ranger (opsional — otomatis bila kosong)',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                items: [
                  for (final ranger in items)
                    DropdownMenuItem(
                      value: ranger.rangerId,
                      child: Text(
                        '${ranger.fullName} • ${ranger.squadNumber}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _rangerId = value),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Catatan untuk ranger (opsional)',
                prefixIcon: Icon(Icons.notes_outlined),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(
                  color: p.critText,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_outlined),
              label: Text(_submitting ? 'Mengirim...' : 'Buat tugas'),
            ),
          ],
        ),
      ),
    );
  }
}
