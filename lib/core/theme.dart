import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Kullanıcının sistemdeki "hareketi azalt" erişilebilirlik tercihini okur.
/// Döngüsel/dekoratif animasyonları bu bayrağa göre kapatırız (WCAG reduced-motion).
extension MotionPreference on BuildContext {
  bool get reduceMotion => MediaQuery.maybeOf(this)?.disableAnimations ?? false;
}

/// Falcım renk paleti — gece laciverti zemin üzerine mum ışığı altını.
abstract final class FalcimColors {
  static const bg = Color(0xFF0F1120);
  static const surface = Color(0xFF1A1D31);
  static const surfaceHigh = Color(0xFF242844);
  static const gold = Color(0xFFE3B458);
  static const goldDim = Color(0xFF9C7B3C);
  static const lilac = Color(0xFF9D8BC7);
  static const text = Color(0xFFF4EFE6);
  static const textDim = Color(0xFFB7B0A4);
  static const danger = Color(0xFFE07A6B);

  /// `danger` DOLGUSU üzerine yazılacak mürekkep.
  ///
  /// Beyaz metin bu somon zeminde yalnız **2.93:1** veriyordu; WCAG AA normal
  /// metin için 4.5:1 ister. Koyu mürekkep **6.12:1** veriyor ve altın CTA'daki
  /// `onPrimary` mantığının aynısı: açık marka dolgusu + koyu yazı.
  ///
  /// `danger`'ın METİN olarak kullanımı (hata yazısı, çerçeveli "Hesabımı Sil")
  /// zaten 6.39:1 ile geçiyor — sorun yalnızca dolgu + beyaz eşleşmesindeydi.
  static const onDanger = Color(0xFF2A0F0A);

  static const success = Color(0xFF7BC49A);
}

/// Diyaloglardaki YIKICI eylem düğmesinin biçimi.
///
/// Temadaki `FilledButton` sayfa CTA'sı için `Size.fromHeight(54)` ister ve bu
/// genişliği SONSUZ yapar. `AlertDialog` böyle bir düğmeyi tek satıra
/// sığdıramayıp eylemleri alt alta dizer: yıkıcı eylem tam genişlikte en altta,
/// "Vazgeç" küçük bir yazı olarak üstte kalır — yani güvenli seçenek görsel
/// olarak ikincilleşir. Genişlik dayatmasını kaldırınca eylemler yan yana
/// dönüyor ve yükseklik 44pt'lik dokunma hedefi tabanında kalıyor.
ButtonStyle dangerDialogButtonStyle() => FilledButton.styleFrom(
  backgroundColor: FalcimColors.danger,
  foregroundColor: FalcimColors.onDanger,
  minimumSize: const Size(0, 44),
);

ThemeData buildFalcimTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: FalcimColors.gold,
      onPrimary: Color(0xFF241A05),
      secondary: FalcimColors.lilac,
      onSecondary: Color(0xFF1A1329),
      surface: FalcimColors.surface,
      onSurface: FalcimColors.text,
      surfaceContainerHighest: FalcimColors.surfaceHigh,
      error: FalcimColors.danger,
    ),
    scaffoldBackgroundColor: FalcimColors.bg,
  );

  final display = GoogleFonts.cormorantGaramond(
    color: FalcimColors.text,
    fontWeight: FontWeight.w600,
  );
  final body = GoogleFonts.nunitoSans(color: FalcimColors.text);

  return base.copyWith(
    textTheme: base.textTheme
        .copyWith(
          displayLarge: display.copyWith(fontSize: 44),
          displayMedium: display.copyWith(fontSize: 36),
          displaySmall: display.copyWith(fontSize: 30),
          headlineMedium: display.copyWith(fontSize: 26),
          headlineSmall: display.copyWith(fontSize: 22),
          titleLarge: body.copyWith(fontSize: 19, fontWeight: FontWeight.w700),
          titleMedium: body.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
          bodyLarge: body.copyWith(fontSize: 16, height: 1.5),
          bodyMedium: body.copyWith(fontSize: 14, height: 1.5),
          bodySmall: body.copyWith(fontSize: 12, color: FalcimColors.textDim),
          labelLarge: body.copyWith(fontSize: 15, fontWeight: FontWeight.w800),
        )
        .apply(bodyColor: FalcimColors.text, displayColor: FalcimColors.text),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: display.copyWith(fontSize: 24),
      iconTheme: const IconThemeData(color: FalcimColors.gold),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: FalcimColors.gold,
        foregroundColor: const Color(0xFF241A05),
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: body.copyWith(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    ),
    // Material'ın varsayılan TextButton'ı 40pt yüksekliğinde — dokunma hedefi
    // tabanı 44pt olduğu için diyalog eylemleri ve satır içi bağlantılar
    // ölçüyü kıl payı kaçırıyordu.
    textButtonTheme: TextButtonThemeData(
      // Yalnızca ölçü: renk ve yazı tipi zaten colorScheme/textTheme'den
      // geliyordu, onlara dokunmak kuralın istemediği bir değişiklik olurdu.
      style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: FalcimColors.gold,
        side: const BorderSide(color: FalcimColors.goldDim),
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: body.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: FalcimColors.surface,
      hintStyle: body.copyWith(color: FalcimColors.textDim),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: FalcimColors.gold, width: 1.4),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    cardTheme: CardThemeData(
      color: FalcimColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: FalcimColors.surfaceHigh,
      contentTextStyle: body.copyWith(fontSize: 14),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dividerTheme: const DividerThemeData(color: Color(0xFF2C3050)),
  );
}
