import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:ultralytics_yolo/ultralytics_yolo.dart';

class MainApp extends StatefulWidget {
  const MainApp({super.key, required this.onBackToMain});

  final VoidCallback onBackToMain;

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  YOLO? _yolo;
  Future<void>? _modelLoadFuture;
  Future<void>? _labelsLoadFuture;

  File? _image;
  List<Detection> detections = [];
  List<String> labels = [];
  String _statusMessage = 'Memuat model...';
  bool _busy = false;

  int originalWidth = 0;
  int originalHeight = 0;

  @override
  void initState() {
    super.initState();
    _modelLoadFuture = loadModel();
    _labelsLoadFuture = loadLabels();
  }

  // ============================================================
  // LOAD MODEL (plugin ultralytics_yolo)
  // ============================================================

  Future<void> loadModel() async {
    // Plugin versi lama dan baru kadang beda cara membaca path model,
    // jadi dicoba beberapa kemungkinan secara berurutan.
    const candidates = <String>['best.tflite'];

    Object? lastError;

    for (final path in candidates) {
      try {
        final yolo = YOLO(
          modelPath: path,
          task: YOLOTask.detect,
          useGpu: false,
        );
        final ok = await yolo.loadModel();

        if (ok == true) {
          _yolo = yolo;
          debugPrint('MODEL LOADED dari "$path"');
          if (mounted) {
            setState(() {
              _statusMessage = 'Model siap. Pilih foto untuk mulai mendeteksi.';
            });
          }
          return;
        }
      } catch (e) {
        lastError = e;
        debugPrint('Gagal load model dari "$path": $e');
      }
    }

    if (mounted) {
      setState(() {
        _statusMessage = 'Gagal memuat model: $lastError';
      });
    }
  }

  // ============================================================
  // LABEL KELAS DARI FILE
  // ============================================================

  Future<void> loadLabels() async {
    try {
      final data = await rootBundle.loadString('assets/labels.txt');
      labels = data
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      debugPrint('Labels (${labels.length}): $labels');
    } catch (e) {
      debugPrint('ERROR LOAD LABELS: $e');
    }
  }

  // ============================================================
  // PICK IMAGE + DETECT
  // ============================================================

  Future<void> pickImage(ImageSource source) async {
    if (_busy) return;

    try {
      await _modelLoadFuture;
      await _labelsLoadFuture;

      final yolo = _yolo;
      if (yolo == null) {
        return;
      }

      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(source: source);
      if (picked == null) return;

      _busy = true;

      final file = File(picked.path);
      final bytes = await file.readAsBytes();
      final decoded = img.decodeImage(bytes);

      if (decoded == null) {
        throw Exception('Gambar tidak dapat dibaca.');
      }

      // Terapkan rotasi EXIF, lalu encode ulang supaya gambar yang dikirim
      // ke model sama persis dengan yang dipakai untuk menggambar kotak.
      final oriented = img.bakeOrientation(decoded);
      final jpgBytes = Uint8List.fromList(img.encodeJpg(oriented, quality: 95));

      originalWidth = oriented.width;
      originalHeight = oriented.height;

      setState(() {
        _image = file;
        detections = [];
        _statusMessage = 'Memproses gambar...';
      });

      await Future<void>.delayed(const Duration(milliseconds: 50));

      final result = await yolo.predict(jpgBytes);
      debugPrint('RAW RESULT: $result');

      final found = parseResult(result, originalWidth, originalHeight);
      found.sort((a, b) => b.confidence.compareTo(a.confidence));
      final selected = found.isEmpty ? <Detection>[] : <Detection>[found.first];

      if (!mounted) return;

      setState(() {
        detections = selected;
        _statusMessage = selected.isEmpty
            ? 'Tidak ada gestur terdeteksi.'
            : 'Terdeteksi satu gestur: ${selected.first.label} '
                  '(${selected.first.confidence.toStringAsFixed(3)}).';
      });
    } catch (e) {
      debugPrint('ERROR PILIH/PROSES GAMBAR: $e');
      if (mounted) {
        setState(() {
          _statusMessage = 'Gagal memproses gambar: $e';
        });
      }
    } finally {
      _busy = false;
    }
  }

  // ============================================================
  // PARSE HASIL PLUGIN
  // ============================================================

  double? _num(dynamic v) => v is num ? v.toDouble() : null;

  List<Detection> parseResult(Map<String, dynamic> result, int imgW, int imgH) {
    final out = <Detection>[];

    void addFromMap(Map b) {
      double? x1 = _num(b['x1']);
      double? y1 = _num(b['y1']);
      double? x2 = _num(b['x2']);
      double? y2 = _num(b['y2']);

      // Format alternatif: boundingBox {left, top, right, bottom}
      if (x1 == null || y1 == null || x2 == null || y2 == null) {
        final bb = b['boundingBox'];
        if (bb is Map) {
          x1 = _num(bb['left']);
          y1 = _num(bb['top']);
          x2 = _num(bb['right']);
          y2 = _num(bb['bottom']);
        }
      }

      if (x1 == null || y1 == null || x2 == null || y2 == null) return;

      // Jika koordinat ternormalisasi (0..1), ubah ke piksel.
      if (max(max(x1.abs(), x2.abs()), max(y1.abs(), y2.abs())) <= 1.5) {
        x1 *= imgW;
        x2 *= imgW;
        y1 *= imgH;
        y2 *= imgH;
      }

      final confidence = _num(b['confidence']) ?? 0.0;
      final rawClass = b['className'] ?? b['class'];
      final rawIndex = b['classIndex'] ?? b['index'];
      final classIndex =
          _num(rawIndex)?.toInt() ??
          (rawIndex is String ? int.tryParse(rawIndex) : null) ??
          (rawClass is num ? rawClass.toInt() : null) ??
          (rawClass is String ? int.tryParse(rawClass) : null);

      String? name;
      if (classIndex != null && classIndex >= 0 && classIndex < labels.length) {
        name = labels[classIndex];
      } else if (rawClass is String) {
        final normalizedClass = rawClass.trim().toLowerCase();
        for (final label in labels) {
          if (label.toLowerCase() == normalizedClass) {
            name = label;
            break;
          }
        }
      }
      if (name == null) return;

      final left = max(0.0, min(x1, x2));
      final top = max(0.0, min(y1, y2));
      final right = min(imgW.toDouble(), max(x1, x2));
      final bottom = min(imgH.toDouble(), max(y1, y2));

      if (right - left <= 1 || bottom - top <= 1) return;

      out.add(
        Detection(
          left: left,
          top: top,
          right: right,
          bottom: bottom,
          confidence: confidence,
          label: name,
        ),
      );
    }

    final boxes = result['boxes'];
    if (boxes is List) {
      for (final b in boxes) {
        if (b is Map) addFromMap(b);
      }
    }

    if (out.isEmpty) {
      final dets = result['detections'];
      if (dets is List) {
        for (final d in dets) {
          if (d is Map) addFromMap(d);
        }
      }
    }

    return out;
  }

  // ============================================================
  // UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('YOLOv11 Detection'),
        leading: BackButton(onPressed: widget.onBackToMain),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton(
                    onPressed: () => pickImage(ImageSource.gallery),
                    child: const Text('Gallery'),
                  ),
                  ElevatedButton(
                    onPressed: () => pickImage(ImageSource.camera),
                    child: const Text('Camera'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text(_statusMessage, textAlign: TextAlign.center),
            ),
            Expanded(
              child: _image == null
                  ? const Center(child: Text('No Image'))
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final double widgetWidth = constraints.maxWidth;
                        final double widgetHeight = constraints.maxHeight;

                        final double imageAspect =
                            originalWidth / originalHeight;
                        final double widgetAspect = widgetWidth / widgetHeight;

                        double displayWidth;
                        double displayHeight;
                        double offsetX = 0;
                        double offsetY = 0;

                        if (imageAspect > widgetAspect) {
                          displayWidth = widgetWidth;
                          displayHeight = widgetWidth / imageAspect;
                          offsetY = (widgetHeight - displayHeight) / 2;
                        } else {
                          displayHeight = widgetHeight;
                          displayWidth = widgetHeight * imageAspect;
                          offsetX = (widgetWidth - displayWidth) / 2;
                        }

                        final double scaleX = displayWidth / originalWidth;
                        final double scaleY = displayHeight / originalHeight;

                        return Stack(
                          children: [
                            Positioned(
                              left: 0,
                              top: 0,
                              width: widgetWidth,
                              height: widgetHeight,
                              child: Image.file(_image!, fit: BoxFit.contain),
                            ),
                            ...detections.map((d) {
                              return Positioned(
                                left: d.left * scaleX + offsetX,
                                top: d.top * scaleY + offsetY,
                                width: d.width * scaleX,
                                height: d.height * scaleY,
                                child: Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: Colors.red,
                                      width: 2,
                                    ),
                                  ),
                                  child: Align(
                                    alignment: Alignment.topLeft,
                                    child: Container(
                                      color: Colors.red,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 2,
                                      ),
                                      child: Text(
                                        '${d.label} '
                                        '${(d.confidence * 100).toStringAsFixed(1)}%',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================================================================
// DETECTION
// ================================================================

class Detection {
  final double left;
  final double top;
  final double right;
  final double bottom;
  final double confidence;
  final String label;

  Detection({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    required this.confidence,
    required this.label,
  });

  double get width => right - left;
  double get height => bottom - top;
}
