// STAGE 3: full-screen camera using the official `camera` package.
// Returns the photo as bytes (Uint8List) with Navigator.pop,
// or null if the user closes it.
import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
// Flutter 3.50 deprecates this facade; retained for the lecturer's lab API.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'theme.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  /// Opens the camera and returns the photo bytes (or null).
  static Future<Uint8List?> takePhoto(BuildContext context) => Navigator.of(
    context,
  ).push<Uint8List>(MaterialPageRoute(builder: (_) => const CameraScreen()));

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  Future<void> _work = Future.value();
  int _generation = 0;
  int _index = 0;
  bool _foreground = true;
  bool _starting = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start(0);
  }

  /// Serialize initialize/dispose: a slow permission result cannot revive a
  /// controller after Back, a camera switch, or a background transition.
  void _start(int index) {
    if (!mounted || !_foreground) return;
    final generation = ++_generation;
    setState(() {
      _starting = true;
      _error = null;
    });
    _work = _work.then((_) => _open(index, generation));
  }

  Future<void> _release() async {
    final old = _controller;
    _controller = null;
    try {
      await old?.dispose();
    } on CameraException {
      /* Already disconnected by Android. */
    }
  }

  Future<void> _open(int index, int generation) async {
    CameraController? candidate;
    try {
      await _release();
      if (!mounted || !_foreground || generation != _generation) return;
      if (_cameras.isEmpty) {
        _cameras = await availableCameras();
        if (_cameras.isEmpty) {
          throw CameraException('NoCamera', 'No camera found on this device.');
        }
        final back = _cameras.indexWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
        );
        if (back >= 0) index = back;
      }
      if (!mounted || !_foreground || generation != _generation) return;
      candidate = CameraController(
        _cameras[index],
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await candidate.initialize();
      if (!mounted || !_foreground || generation != _generation) return;
      final ready = candidate;
      candidate = null; // ownership transferred to this screen
      setState(() {
        _controller = ready;
        _index = index;
        _error = null;
      });
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = e is CameraException
              ? e.code.startsWith('CameraAccess')
                    ? 'Camera permission was denied. Allow it in Settings > Apps.'
                    : e.code == 'NoCamera'
                    ? e.description
                    : 'Camera error: ${e.description ?? e.code}'
              : 'Camera is unavailable on this device. Please try again.',
        );
      }
    } finally {
      try {
        await candidate?.dispose();
      } on CameraException {
        /* Disconnected. */
      }
      if (mounted && generation == _generation) {
        setState(() => _starting = false);
      }
    }
  }

  Future<void> _capture() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized || _busy || _starting) return;
    final generation = _generation;
    setState(() => _busy = true);
    try {
      final XFile file = await c.takePicture();
      final bytes = await file.readAsBytes();
      if (mounted && _foreground && generation == _generation) {
        Navigator.pop(context, bytes);
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = 'Could not take photo. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _foreground = true;
      if (!_starting && _controller == null) _start(_index);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        (state == AppLifecycleState.inactive && _controller != null)) {
      _foreground = false;
      ++_generation;
      setState(() {
        _starting = false;
        _busy = false;
      });
      _work = _work.then((_) => _release());
    }
    // An initial Android permission prompt can temporarily be inactive.
    // Wait for its result; paused/hidden still invalidate an unfinished start.
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ++_generation;
    unawaited(_work.then((_) => _release()));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 14, bottom: 12),
              child: Eyebrow('Frame your whole fit', color: Colors.white70),
            ),
            Expanded(
              child: Center(
                child: _error != null
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white),
                            ),
                            const SizedBox(height: 16),
                            TextButton.icon(
                              onPressed: _starting
                                  ? null
                                  : () => _start(_index),
                              icon: const Icon(Icons.refresh),
                              label: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : (c == null || !c.value.isInitialized)
                    ? const CircularProgressIndicator()
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: CameraPreview(c),
                        ),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    tooltip: 'Close',
                    iconSize: 32,
                    color: Colors.white,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                  // Shutter button
                  Semantics(
                    button: true,
                    label: 'Take photo',
                    enabled: c != null && !_busy && !_starting,
                    child: GestureDetector(
                      onTap: c != null && !_busy && !_starting
                          ? _capture
                          : null,
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 4),
                        ),
                        padding: const EdgeInsets.all(5),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _busy ? Colors.white38 : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Switch camera',
                    iconSize: 32,
                    color: Colors.white,
                    icon: const Icon(Icons.cameraswitch),
                    onPressed: _cameras.length < 2 || _starting || _busy
                        ? null
                        : () => _start((_index + 1) % _cameras.length),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
