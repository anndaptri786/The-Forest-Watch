import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/camera/camera_providers.dart';
import 'report_wizard_controller.dart';

/// Halaman kamera in-app untuk foto bukti ground-check (PRD F-05).
///
/// Hasil foto (sudah ber-watermark) dikembalikan sebagai path lewat
/// `context.pop(path)`.
class CameraCapturePage extends ConsumerStatefulWidget {
  const CameraCapturePage({super.key});

  @override
  ConsumerState<CameraCapturePage> createState() => _CameraCapturePageState();
}

class _CameraCapturePageState extends ConsumerState<CameraCapturePage> {
  CameraController? _controller;
  bool _initializing = true;
  bool _capturing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startCamera();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _startCamera() async {
    setState(() {
      _initializing = true;
      _error = null;
    });
    try {
      final permission = await Permission.camera.request();
      if (!permission.isGranted) {
        setState(() {
          _initializing = false;
          _error = 'Izin kamera ditolak. Aktifkan izin kamera dari pengaturan '
              'aplikasi untuk mengambil foto bukti.';
        });
        return;
      }
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _initializing = false;
          _error = 'Kamera tidak tersedia di perangkat ini.';
        });
        return;
      }
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _initializing = false;
      });
    } on CameraException catch (error) {
      setState(() {
        _initializing = false;
        _error = 'Kamera tidak dapat dibuka (${error.code}).';
      });
    } catch (_) {
      setState(() {
        _initializing = false;
        _error = 'Kamera tidak dapat dibuka. Coba lagi.';
      });
    }
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || _capturing) return;
    final location = ref.read(reportWizardProvider).location;
    if (location == null) {
      _showMessage('Lokasi GPS belum tersedia.');
      return;
    }
    setState(() => _capturing = true);
    try {
      final shot = await controller.takePicture();
      final path =
          await ref.read(photoCaptureServiceProvider).watermark.applyFromFile(
                shot.path,
                capturedAt: DateTime.now(),
                latitude: location.latitude,
                longitude: location.longitude,
              );
      if (!mounted) return;
      context.pop(path);
    } catch (_) {
      if (!mounted) return;
      setState(() => _capturing = false);
      _showMessage('Gagal mengambil foto. Coba lagi.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Ambil Foto Bukti'),
        leading: IconButton(
          tooltip: 'Tutup',
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.videocam_off_outlined,
                color: Colors.white70,
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _startCamera,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }
    if (_initializing || _controller == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text(
              'Menyiapkan kamera...',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      );
    }
    return Stack(
      children: [
        Center(child: CameraPreview(_controller!)),
        Positioned(
          bottom: 24,
          left: 0,
          right: 0,
          child: Center(
            child: GestureDetector(
              onTap: _capture,
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: Colors.white24, width: 4),
                ),
                child: _capturing
                    ? const Padding(
                        padding: EdgeInsets.all(22),
                        child: CircularProgressIndicator(strokeWidth: 3),
                      )
                    : const Icon(
                        Icons.photo_camera,
                        color: Colors.black,
                        size: 34,
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
