import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/l10n.dart';
import '../../core/providers.dart';
import '../../core/repositories.dart';
import '../../core/theme.dart';
import '../../shared/widgets.dart';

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
  bool _premium = false;

  Future<void> _pick(int slot) async {
    final l10n = context.l10n;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.photo_camera_outlined,
                color: FalcimColors.gold,
              ),
              title: Text(l10n.capTakePhoto),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: FalcimColors.gold,
              ),
              title: Text(l10n.capChooseGallery),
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.capPhotoError)));
      }
    }
  }

  Future<void> _submit(bool premium) async {
    final l10n = context.l10n;
    final photos = _photos.whereType<XFile>().toList();
    if (photos.isEmpty) return;
    HapticFeedback.mediumImpact();
    setState(() => _submitting = true);
    try {
      final fortuneId = await ref
          .read(fortuneRepositoryProvider)
          .createFortune(
            falciId: widget.falciId,
            photos: photos,
            premium: premium,
          );
      if (mounted) context.pushReplacement('/reading/$fortuneId');
    } catch (_) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.capSubmitError)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final slots = <(String, String, bool)>[
      (l10n.capSlot1Title, l10n.capSlot1Hint, true),
      (l10n.capSlot2Title, l10n.capSlot2Hint, false),
      (l10n.capSlot3Title, l10n.capSlot3Hint, false),
    ];
    final hasRequired = _photos[0] != null;
    final profile = ref.watch(profileProvider).value;
    final credits = profile?.credits ?? 0;
    // Standart fal yalnız ücretsiz hak varsa (günlük hak ya da reklamla
    // kazanılmış bonus); hak yoksa premium'a yönlendir.
    final canUseDuz = profile?.hasFreeStandardFal ?? true;
    final effectivePremium = _premium || !canUseDuz;
    // Premium seçili ama kredi yok → gönderim yerine paywall.
    final needsPurchase = effectivePremium && credits < 1;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.capTitle)),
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
                    Text(
                      l10n.capPrepareTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    _Step(no: '1', text: l10n.capStep1),
                    _Step(no: '2', text: l10n.capStep2),
                    _Step(no: '3', text: l10n.capStep3),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            ...List.generate(3, (i) {
              final (title, hint, required) = slots[i];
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
            const SizedBox(height: 12),

            // ---- Fal türü seçimi ----
            Text(
              l10n.capChooseType,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            ReadingModeCard(
              title: l10n.capStandardTitle,
              subtitle: l10n.capStandardSubtitle,
              badge: l10n.capBadgeFree,
              icon: Icons.article_outlined,
              selected: !effectivePremium,
              enabled: canUseDuz,
              disabledHint: l10n.capDailyUsedHint,
              onTap: canUseDuz ? () => setState(() => _premium = false) : null,
            ),
            const SizedBox(height: 10),
            ReadingModeCard(
              title: l10n.capPremiumTitle,
              subtitle: l10n.capPremiumSubtitle,
              badge: l10n.capBadge1Credit,
              icon: Icons.graphic_eq,
              selected: effectivePremium,
              enabled: true,
              highlight: true,
              disabledHint: '',
              onTap: () => setState(() => _premium = true),
            ),
            if (effectivePremium && credits < 1)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 16,
                      color: FalcimColors.gold,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        l10n.capNoCreditHint,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),

            // Kredisiz premium GÖNDERİLMEZ: eskiden düğme açık kalıyor,
            // kullanıcı fotoğrafları yükleyip bekledikten sonra sunucudan
            // "kredin yok" duvarına çarpıyordu. Yükleme öncesi paywall'a gider.
            FilledButton(
              onPressed: _submitting
                  ? null
                  : needsPurchase
                  ? () => context.push('/paywall')
                  : hasRequired
                  ? () => _submit(effectivePremium)
                  : null,
              child: _submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      needsPurchase
                          ? l10n.creditsGet
                          : effectivePremium
                          ? l10n.capSendPremium
                          : l10n.capSendStandard,
                    ),
            ),
            if (!hasRequired)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.capRequiredPhoto,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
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
            child: Text(
              no,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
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
                        child: const Icon(
                          Icons.add_a_photo_outlined,
                          color: FalcimColors.textDim,
                        ),
                      )
                    : Image.file(
                        File(photo!.path),
                        width: 68,
                        height: 68,
                        fit: BoxFit.cover,
                      ),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (required)
                        Text(' *', style: TextStyle(color: FalcimColors.gold)),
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
