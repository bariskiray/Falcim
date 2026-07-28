import 'package:falcim/core/providers.dart';
import 'package:falcim/core/theme.dart';
import 'package:falcim/features/auth/account_screen.dart';
import 'package:falcim/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ekranı ağ olmadan çizer. Sağlayıcılar tembel olduğundan Supabase'e
/// dokunulmadığı sürece ProviderScope boş kalabilir.
///
/// Yönetim modu istisnadır: bağlı kimlik listesini okur, o yüzden [linked]
/// verildiğinde `linkedIdentityProvider` gerçek oturum yerine sahte değerle
/// değiştirilir.
Future<void> pumpAccount(
  WidgetTester tester, {
  AccountMode mode = AccountMode.protect,
  Set<String>? linked,
  String? email,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (linked != null)
          linkedIdentityProvider.overrideWithValue((
            email: email,
            providers: linked,
          )),
      ],
      child: MaterialApp(
        theme: buildFalcimTheme(),
        locale: const Locale('tr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: AccountScreen(initialMode: mode),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('koruma modunda amaç metni ve e-posta yolu görünür', (
    tester,
  ) async {
    await pumpAccount(tester);
    expect(
      find.text('Falların ve kredilerin bu telefona bağlı'),
      findsOneWidget,
    );
    // Apple/Google yapılandırılmadığında düğmeleri GİZLENİR; e-posta her
    // koşulda kalan yedek yoldur (AuthConfig zarif düşüş).
    expect(find.text('E-posta ile devam et'), findsOneWidget);
    expect(find.text('Zaten hesabım var'), findsOneWidget);
  });

  testWidgets('giriş moduna geçilince başlık ve gerekçe değişir', (
    tester,
  ) async {
    await pumpAccount(tester);
    await tester.tap(find.text('Zaten hesabım var'));
    await tester.pumpAndSettle();

    expect(find.text('Hesabına dön'), findsOneWidget);
    expect(find.text('Yeni hesap koruyacağım'), findsOneWidget);
  });

  testWidgets('geçersiz e-posta sunucuya gitmeden uyarı üretir', (
    tester,
  ) async {
    await pumpAccount(tester);
    await tester.tap(find.text('E-posta ile devam et'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'bu-adres-degil');
    await tester.tap(find.text('Kod Gönder'));
    await tester.pumpAndSettle();

    expect(find.text('Geçerli bir e-posta adresi gir.'), findsOneWidget);
    // Kod adımına GEÇİLMEMELİ — aksi hâlde kullanıcı hiç gelmeyecek bir
    // e-postayı bekler. (Ağ çağrısı da yapılmadı: Supabase'e hiç dokunulmadı.)
    expect(find.text('Doğrula'), findsNothing);
  });

  testWidgets('hata ekran okuyucuya duyurulur ve odak alana geri döner', (
    tester,
  ) async {
    await pumpAccount(tester);
    await tester.tap(find.text('E-posta ile devam et'));
    await tester.pumpAndSettle();

    // Odağı alandan al: kullanıcı yazıp düğmeye bastığında olan budur.
    await tester.enterText(find.byType(TextField), 'gecersiz');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kod Gönder'));
    await tester.pumpAndSettle();

    // liveRegion olmadan VoiceOver/TalkBack hatanın belirdiğini duyurmaz.
    expect(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.liveRegion == true,
      ),
      findsOneWidget,
    );
    // Odak hatalı alana dönmeli; kullanıcı düzeltmek için tekrar dokunmasın.
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.focusNode?.hasFocus, isTrue);
  });

  testWidgets('e-posta alanının etiketi yazarken de görünür kalır', (
    tester,
  ) async {
    await pumpAccount(tester);
    await tester.tap(find.text('E-posta ile devam et'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'ali@ornek.com');
    await tester.pumpAndSettle();

    // Yalnız placeholder kullanılsaydı yazmaya başlayınca alanın ne olduğu
    // kaybolurdu (WCAG input-labels).
    expect(find.text('E-posta adresin'), findsOneWidget);
  });

  testWidgets('geri düğmesi kod adımından adres adımına döner', (tester) async {
    await pumpAccount(tester);
    await tester.tap(find.text('E-posta ile devam et'));
    await tester.pumpAndSettle();
    expect(find.text('Kod Gönder'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    // Ekranı kapatmak yerine sağlayıcı listesine dönmeli
    expect(find.text('E-posta ile devam et'), findsOneWidget);
  });

  testWidgets('SİSTEM geri hareketi de aynı adım yolunu izler', (tester) async {
    // Android donanım geri tuşu / iOS kenar kaydırma AppBar düğmesinden farklı
    // davranırsa kullanıcı girdiği adresi kaybeder: PopScope olmadan bu
    // hareket tüm ekranı kapatırdı.
    await pumpAccount(tester);
    await tester.tap(find.text('E-posta ile devam et'));
    await tester.pumpAndSettle();
    expect(find.text('Kod Gönder'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('E-posta ile devam et'), findsOneWidget);
    expect(find.text('Kod Gönder'), findsNothing);
  });

  group('yönetim modu', () {
    testWidgets('tek yöntem kaldıysa ÇIKAR düğmesi hiç görünmez', (
      tester,
    ) async {
      // Son kimliğini çıkaran kullanıcı hesabına bir daha giremez. Düğmeyi
      // gösterip sunucu hatasıyla reddetmek yerine nedeni yazılır.
      await pumpAccount(
        tester,
        mode: AccountMode.manage,
        linked: {'email'},
        email: 'ali@ornek.com',
      );

      expect(find.text('E-posta'), findsOneWidget);
      expect(find.textContaining('ali@ornek.com'), findsOneWidget);
      expect(find.textContaining('Tek giriş yöntemin'), findsOneWidget);
      expect(find.text('Çıkar'), findsNothing);
    });

    testWidgets('ikinci yöntem bağlıyken her satır çıkarılabilir', (
      tester,
    ) async {
      await pumpAccount(
        tester,
        mode: AccountMode.manage,
        linked: {'apple', 'email'},
        email: 'ali@ornek.com',
      );

      expect(find.text('Apple'), findsOneWidget);
      expect(find.text('E-posta'), findsOneWidget);
      expect(find.text('Çıkar'), findsNWidgets(2));
      expect(find.textContaining('Tek giriş yöntemin'), findsNothing);
    });

    testWidgets('e-posta düğmesi bağlı olup olmamasına göre ad değiştirir', (
      tester,
    ) async {
      // Bağlıyken "ekle" demek yanıltıcı olurdu: updateUser adresi DEĞİŞTİRİR.
      await pumpAccount(
        tester,
        mode: AccountMode.manage,
        linked: {'email'},
        email: 'ali@ornek.com',
      );
      expect(find.text('E-posta adresini değiştir'), findsOneWidget);
      expect(find.text('E-posta ekle'), findsNothing);

      await pumpAccount(tester, mode: AccountMode.manage, linked: {'apple'});
      expect(find.text('E-posta ekle'), findsOneWidget);
      expect(find.text('Başka bir yöntem ekle'), findsOneWidget);
      expect(find.text('E-posta adresini değiştir'), findsNothing);
    });
  });
}
