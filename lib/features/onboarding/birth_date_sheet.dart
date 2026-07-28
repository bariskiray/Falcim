import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../core/l10n.dart';
import '../../core/theme.dart';

/// Doğum tarihi seçiminin sonucu.
///
/// `showModalBottomSheet` "kapatıldı"yı yalnız `null` ile bildirebiliyor; alan
/// isteğe bağlı olduğu için "vazgeçildi" ile "temizlendi"yi ayırmak şart —
/// yoksa bir kez seçilen tarih bir daha geri alınamaz.
class BirthDateSelection {
  const BirthDateSelection(this.date);

  /// `null` → kullanıcı tarihi temizledi.
  final DateTime? date;
}

/// Doğum tarihi için gün/ay/yıl tekerlekli alt sayfa.
///
/// Material'ın takvim diyaloğu doğum tarihi için iki yönden kötüydü: yıl
/// seçmek ayrı bir moda geçip uzun bir ızgarada gezinmeyi gerektiriyordu
/// (25 yıl geriye gitmek onlarca dokunuş), ve M3'ün varsayılan diyalog
/// yüzeyleri temada tanımlı olmadığı için uygulamanın gece laciverti
/// paletinin dışında gri tonlarda açılıyordu. Tekerlek her alan için tek
/// hareket, tema da tamamen bizim.
class BirthDateSheet extends StatefulWidget {
  const BirthDateSheet({super.key, this.initial});

  final DateTime? initial;

  static Future<BirthDateSelection?> show(
    BuildContext context, {
    DateTime? initial,
  }) {
    return showModalBottomSheet<BirthDateSelection>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: FalcimColors.bg,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => BirthDateSheet(initial: initial),
    );
  }

  @override
  State<BirthDateSheet> createState() => _BirthDateSheetState();
}

class _BirthDateSheetState extends State<BirthDateSheet> {
  /// Yaş aralığı: mağaza yaş sınırı (13) ile makul üst sınır (90).
  static const _minAge = 13;
  static const _maxAge = 90;
  static const _itemExtent = 40.0;

  late final DateTime _minDate;
  late final DateTime _maxDate;
  late final FixedExtentScrollController _dayCtrl;
  late final FixedExtentScrollController _monthCtrl;
  late final FixedExtentScrollController _yearCtrl;

  late int _day;
  late int _month;
  late int _year;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _minDate = DateTime(now.year - _maxAge, 1, 1);
    _maxDate = DateTime(now.year - _minAge, now.month, now.day);
    final seed = _clamp(
      widget.initial ?? DateTime(now.year - 25, now.month, now.day),
    );
    _day = seed.day;
    _month = seed.month;
    _year = seed.year;
    _dayCtrl = FixedExtentScrollController(initialItem: _day - 1);
    _monthCtrl = FixedExtentScrollController(initialItem: _month - 1);
    _yearCtrl = FixedExtentScrollController(initialItem: _year - _minDate.year);
  }

  DateTime _clamp(DateTime date) {
    if (date.isBefore(_minDate)) return _minDate;
    if (date.isAfter(_maxDate)) return _maxDate;
    return date;
  }

  @override
  void dispose() {
    _dayCtrl.dispose();
    _monthCtrl.dispose();
    _yearCtrl.dispose();
    super.dispose();
  }

  /// Üst sınır yılında ay listesi bugünün ayında biter — kullanıcı 13 yaşın
  /// altına düşen bir tarihe hiç kaydıramaz (sessizce düzeltmek yerine).
  int get _monthCount => _year == _maxDate.year ? _maxDate.month : 12;

  int get _dayCount => _year == _maxDate.year && _month == _maxDate.month
      ? _maxDate.day
      : DateUtils.getDaysInMonth(_year, _month);

  void _onYearChanged(int index) {
    setState(() {
      _year = _minDate.year + index;
      _fixOverflow();
    });
  }

  void _onMonthChanged(int index) {
    setState(() {
      _month = index + 1;
      _fixOverflow();
    });
  }

  void _onDayChanged(int index) => setState(() => _day = index + 1);

  /// Yıl/ay değişince kısalan listelerde seçimi geçerli aralığa çeker
  /// (31 Mart → Şubat, ya da üst sınır yılında ileri bir ay).
  void _fixOverflow() {
    if (_month > _monthCount) {
      _month = _monthCount;
      _snap(_monthCtrl, _month - 1);
    }
    if (_day > _dayCount) {
      _day = _dayCount;
      _snap(_dayCtrl, _day - 1);
    }
  }

  void _snap(FixedExtentScrollController controller, int item) {
    final reduceMotion = context.reduceMotion;
    // Liste yeni uzunluğuyla kurulmadan önce hizalama isteği boşa gider.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!controller.hasClients) return;
      if (reduceMotion) {
        controller.jumpToItem(item);
      } else {
        controller.animateToItem(
          item,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _confirm() {
    HapticFeedback.selectionClick();
    Navigator.pop(context, BirthDateSelection(DateTime(_year, _month, _day)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final localeCode = Localizations.localeOf(context).languageCode;
    final monthFormat = DateFormat.MMMM(localeCode);
    // Küçük ekranlarda tekerlek başlık ve düğmeleri dışarı itmesin.
    final wheelHeight = math.min(200.0, MediaQuery.sizeOf(context).height * 0.3);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: FalcimColors.surfaceHigh,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 4),
                child: Column(
                  children: [
                    Text(
                      l10n.onbBirthdayTitle,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.onbBirthdaySubtitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _caption(l10n.onbBirthdayDay, 2),
              _caption(l10n.onbBirthdayMonth, 3),
              _caption(l10n.onbBirthdayYear, 2),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: wheelHeight,
            child: Stack(
              children: [
                // Seçili satırın altındaki ortak bant — üç tekerleği tek bir
                // alan gibi gösterir.
                Center(
                  child: Container(
                    height: _itemExtent + 4,
                    decoration: BoxDecoration(
                      color: FalcimColors.surfaceHigh,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: FalcimColors.goldDim.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    _wheel(
                      controller: _dayCtrl,
                      flex: 2,
                      count: _dayCount,
                      selectedIndex: _day - 1,
                      onChanged: _onDayChanged,
                      label: (i) => '${i + 1}',
                    ),
                    _wheel(
                      controller: _monthCtrl,
                      flex: 3,
                      count: _monthCount,
                      selectedIndex: _month - 1,
                      onChanged: _onMonthChanged,
                      label: (i) => monthFormat.format(DateTime(2024, i + 1)),
                    ),
                    _wheel(
                      controller: _yearCtrl,
                      flex: 2,
                      count: _maxDate.year - _minDate.year + 1,
                      selectedIndex: _year - _minDate.year,
                      onChanged: _onYearChanged,
                      label: (i) => '${_minDate.year + i}',
                    ),
                  ],
                ),
                // Uçlardaki satırları zemine karıştır (tekerlek hissi).
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          FalcimColors.bg,
                          FalcimColors.bg.withValues(alpha: 0),
                          FalcimColors.bg.withValues(alpha: 0),
                          FalcimColors.bg,
                        ],
                        stops: const [0, 0.28, 0.72, 1],
                      ),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              if (widget.initial != null) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        Navigator.pop(context, const BirthDateSelection(null)),
                    child: Text(l10n.onbBirthdayClear),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: _confirm,
                  child: Text(l10n.commonDone),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _caption(String text, int flex) => Expanded(
    flex: flex,
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );

  Widget _wheel({
    required FixedExtentScrollController controller,
    required int flex,
    required int count,
    required int selectedIndex,
    required ValueChanged<int> onChanged,
    required String Function(int index) label,
  }) {
    final theme = Theme.of(context);
    return Expanded(
      flex: flex,
      child: CupertinoPicker.builder(
        scrollController: controller,
        itemExtent: _itemExtent,
        squeeze: 1.15,
        diameterRatio: 1.6,
        magnification: 1.04,
        useMagnifier: true,
        backgroundColor: Colors.transparent,
        // Ortak bandı Stack'te kendimiz çiziyoruz.
        selectionOverlay: const SizedBox.shrink(),
        onSelectedItemChanged: onChanged,
        childCount: count,
        itemBuilder: (context, index) {
          final selected = index == selectedIndex;
          return Center(
            child: Text(
              label(index),
              maxLines: 1,
              style: selected
                  ? theme.textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      color: FalcimColors.gold,
                    )
                  : theme.textTheme.bodyLarge?.copyWith(
                      color: FalcimColors.textDim,
                    ),
            ),
          );
        },
      ),
    );
  }
}
