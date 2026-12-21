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
  AccountMode mode = AccountMode.connect,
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
        home: AccountScreen(mode: mode),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('bağlama adımında amaç metni ve e-posta yolu görünür', (
    tester,
  ) async {
    await pumpAccount(tester);
    expect(find.text('Falların bu telefonda kalmasın'), findsOneWidget);
    // Apple/Google yapılandırılmadığında düğmeleri GİZLENİR; e-posta her
    // koşulda kalan yedek yoldur (AuthConfig zarif düşüş).
    expect(find.text('E-posta ile devam et'), findsOneWidget);
  });

  testWidgets('kullanıcıya "kayıt mı, giriş mi" DİYE SORULMAZ', (tester) async {
    // Bir kimliğin kayıtlı olup olmadığını yalnızca sunucu bilir. Kullanıcıyı
    // kendini sınıflandırmaya zorlamak, yanlış dalı seçtiğinde onu ya boş bir
    // hesaba ya da "hesap bulunamadı" hatasına düşürüyordu; artık iki durumu
    // da aynı düğme çözüyor. Bu çatal geri gelirse test kırılsın.
    await pumpAccount(tester);
    expect(find.text('Zaten hesabım var'), findsNothing);
    expect(find.text('Yeni hesap koruyacağım'), findsNothing);
    expect(find.text('Giriş Yap'), findsNothing);
    // Ekranda tek karar kalmalı: hangi yöntem.
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('başlık ADIMA göre değişir — kullanıcı nerede olduğunu bilir', (
    tester,
  ) async {
    // Başlık bloğu yalnız ilk adımda duruyor; sonraki adımlarda bağlamı
    // taşıyan tek şey AppBar başlığıdır.
    await pumpAccount(tester);
    expect(find.text('Hesabın'), findsOneWidget);

    await tester.tap(find.text('E-posta ile devam et'));
    await tester.pumpAndSettle();
    // Düğme metni artık başlıkta: alan adı + başlık aynı anda görünür.
    expect(find.text('E-posta ile devam et'), findsOneWidget);
    expect(find.text('Hesabın'), findsNothing);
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
