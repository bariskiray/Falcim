import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/repositories.dart';
import '../../core/theme.dart';

const _slots = [
  ('Fincanın içi', 'Telvenin göründüğü açıdan', true),
  ('Fincan yandan', 'Kenar desenleri için', false),
  ('Tabak', 'Tabağa yapışan telve', false),
];

class CaptureScreen extends ConsumerStatefulWidget {
  const CaptureScreen({super.key, required this.falciId});

  final String falciId;

  @override
  ConsumerState<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends ConsumerState<CaptureScreen> {
  final _picker = ImagePicker();
  final List<XFile?> _photos = [null, null, null];
  bool _submitting = false;

  Future<void> _pick(int slot) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined,
                  color: FalcimColors.gold),
              title: const Text('Fotoğraf çek'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined,
                  color: FalcimColors.gold),
              title: const Text('Galeriden seç'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    try {
      // 1600px + %80 kalite: vision maliyetini düşük tutar, detay yeterli
      final photo = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
      if (photo != null) setState(() => _photos[slot] = photo);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Fotoğraf alınamadı. Kamera iznini kontrol et.')),
        );
      }
    }
  }

  Future<void> _submit() async {
    final photos = _photos.whereType<XFile>().toList();
    if (photos.isEmpty) return;
    setState(() => _submitting = true);
    try {
      final fortuneId = await ref
          .read(fortuneRepositoryProvider)
          .createFortune(falciId: widget.falciId, photos: photos);
      if (mounted) context.pushReplacement('/reading/$fortuneId');
    } catch (_) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gönderilemedi, tekrar dene.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasRequired = _photos[0] != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Fincanını Göster')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Fincanını hazırla ✨',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 10),
                    const _Step(no: '1', text: 'Kahveni bitir, fincanı tabağa ters kapat.'),
                    const _Step(no: '2', text: 'Birkaç dakika soğumasını bekle — telve desenini çizsin.'),
                    const _Step(no: '3', text: 'Fincanı aç, bol ışıkta net fotoğraflar çek.'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            ...List.generate(3, (i) {
              final (title, hint, required) = _slots[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _PhotoSlot(
                  title: title,
                  hint: hint,
                  required: required,
                  photo: _photos[i],
                  onTap: () => _pick(i),
                  onClear: _photos[i] == null
                      ? null
                      : () => setState(() => _photos[i] = null),
                ),
              );
            }),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: hasRequired && !_submitting ? _submit : null,
              child: _submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Falımı Gönder 🔮'),
            ),
            if (!hasRequired)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Fincanın içinin fotoğrafı zorunlu.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall),
              ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.no, required this.text});

  final String no;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 11,
            backgroundColor: FalcimColors.goldDim,
            child: Text(no,
                style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 10),
          Expanded(
              child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({
    required this.title,
    required this.hint,
    required this.required,
    required this.photo,
    required this.onTap,
    this.onClear,
  });

  final String title;
  final String hint;
  final bool required;
  final XFile? photo;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 92,
        decoration: BoxDecoration(
          color: FalcimColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: photo != null ? FalcimColors.gold : FalcimColors.surfaceHigh,
          ),
        ),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: photo == null
                    ? Container(
                        width: 68,
                        height: 68,
                        color: FalcimColors.surfaceHigh,
                        child: const Icon(Icons.add_a_photo_outlined,
                            color: FalcimColors.textDim),
                      )
                    : Image.file(File(photo!.path),
                        width: 68, height: 68, fit: BoxFit.cover),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(title,
                          style: Theme.of(context).textTheme.titleMedium),
                      if (required)
                        Text(' *',
                            style: TextStyle(color: FalcimColors.gold)),
                    ],
                  ),
                  Text(hint, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            if (onClear != null)
              IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close, size: 20),
              ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}
