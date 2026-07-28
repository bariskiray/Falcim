import 'package:falcim/core/theme.dart';
import 'package:falcim/features/onboarding/onboarding_screen.dart';
import 'package:falcim/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ekranı ağ olmadan çizer: profil/auth sağlayıcıları yalnızca kaydetme ve
/// "zaten hesabım var" yollarında okunuyor, o yollara girilmedikçe tembel
/// kalıyorlar — bu yüzden ProviderScope boş olabilir.
Future<void> pumpOnboarding(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: buildFalcimTheme(),
        locale: const Locale('tr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const OnboardingScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// 1. adımı doldurup 2. adıma geçer.
Future<void> goToStep2(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).first, 'Barış');
  await tester.pump();
  await tester.tap(find.text('Devam Et'));
  await tester.pumpAndSettle();
  expect(find.text('Seni tanıyalım'), findsOneWidget);
}

void main() {
  testWidgets('geri oku yalnızca ilk adımdan sonra görünür', (tester) async {
    await pumpOnboarding(tester);
    expect(find.byTooltip('Geri'), findsNothing);

    await goToStep2(tester);
    expect(find.byTooltip('Geri'), findsOneWidget);
  });

  testWidgets('geri oku bir adım geriletir ve girilen ad korunur', (
    tester,
  ) async {
    await pumpOnboarding(tester);
    await goToStep2(tester);

    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();

    expect(find.text('Hoş geldin!'), findsOneWidget);
    expect(find.text('Barış'), findsOneWidget);
    expect(find.byTooltip('Geri'), findsNothing);
  });

  // Onboarding yığındaki tek rota: sistem geri tuşu yakalanmazsa uygulamadan
  // çıkar ve girilenler uçar.
  testWidgets('Android sistem geri tuşu ekranı bırakmadan adım geriletir', (
    tester,
  ) async {
    await pumpOnboarding(tester);
    await goToStep2(tester);

    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(handled, isTrue);
    expect(find.text('Hoş geldin!'), findsOneWidget);
    expect(find.text('Barış'), findsOneWidget);
  });

  testWidgets('ilk adımda sistem geri tuşu rotayı kapatmaya bırakılır', (
    tester,
  ) async {
    await pumpOnboarding(tester);

    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    // Tek rota olduğu için pop edilecek bir şey yok; önemli olan PopScope'un
    // olayı YUTMAMASI — gerçek cihazda uygulama normal şekilde arkaya alınır.
    expect(handled, isFalse);
    expect(find.text('Hoş geldin!'), findsOneWidget);
  });
}
