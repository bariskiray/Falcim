// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get commonContinue => 'Devam Et';

  @override
  String get commonCancel => 'Vazgeç';

  @override
  String get commonSave => 'Kaydet';

  @override
  String get commonClose => 'Kapat';

  @override
  String get commonDone => 'Tamam';

  @override
  String get commonBack => 'Geri';

  @override
  String get commonHome => 'Ana Sayfa';

  @override
  String get commonRetry => 'Tekrar dene';

  @override
  String get creditsGet => 'Kredi Al';

  @override
  String get langTurkish => 'Türkçe';

  @override
  String get langEnglish => 'English';

  @override
  String get splashTagline => 'Fincanın dile gelsin';

  @override
  String splashAuthError(String message) {
    return 'Bağlantı kurulamadı: $message';
  }

  @override
  String get splashConnError => 'Bağlantı kurulamadı. İnternetini kontrol et.';

  @override
  String get onbWelcomeTitle => 'Hoş geldin!';

  @override
  String get onbWelcomeSubtitle =>
      'Falcın sana adınla hitap etsin. Sana ne diyelim?';

  @override
  String get onbNameHint => 'Adın';

  @override
  String get onbBirthdayOptional => 'Doğum tarihin (isteğe bağlı)';

  @override
  String get onbBirthdayTitle => 'Doğum tarihin';

  @override
  String get onbBirthdaySubtitle =>
      'Yıldız haritan yorumuna renk katsın. İstersen boş bırak.';

  @override
  String get onbBirthdayDay => 'Gün';

  @override
  String get onbBirthdayMonth => 'Ay';

  @override
  String get onbBirthdayYear => 'Yıl';

  @override
  String get onbBirthdayClear => 'Temizle';

  @override
  String get onbAboutTitle => 'Seni tanıyalım';

  @override
  String get onbAboutSubtitle =>
      'Falcın yorumunu sana göre yapsın. (İstersen boş bırak)';

  @override
  String get onbRelationshipLabel => 'Gönül durumun';

  @override
  String get onbTopicsLabel => 'Fincanında en çok neyi merak ediyorsun?';

  @override
  String get onbConsentTitle => 'Son bir şey';

  @override
  String get onbConsentSubtitle => 'Fincanını açmadan önce bilmen gerekenler:';

  @override
  String get onbConsentInfo1 =>
      'Falcım eğlence amaçlıdır. Fallar sağlık, hukuk ya da yatırım tavsiyesi değildir.';

  @override
  String get onbConsentInfo2 =>
      'Fincan fotoğrafların yalnızca falını üretmek için kullanılır ve 30 gün içinde silinir.';

  @override
  String get onbConsentInfo3 => 'Hediye 1 kredin hazır — ilk falın bizden!';

  @override
  String get onbConsentCheckbox =>
      'Okudum, anladım. Fallar eğlence amaçlıdır ve kişisel verilerimin bu kapsamda işlenmesini kabul ediyorum.';

  @override
  String get onbContinue => 'Devam Et';

  @override
  String get onbCupReady => 'Fincanım Hazır ☕';

  @override
  String get onbSaveError => 'Kaydedilemedi, tekrar dene.';

  @override
  String get onbRelSingle => 'Bekârım';

  @override
  String get onbRelRelationship => 'İlişkim var';

  @override
  String get onbRelMarried => 'Evliyim';

  @override
  String get onbRelComplicated => 'Karışık 💫';

  @override
  String get topicLove => '❤️ Aşk';

  @override
  String get topicCareer => '💼 Kariyer';

  @override
  String get topicMoney => '🪙 Para & Kısmet';

  @override
  String get topicWellbeing => '🌿 İyi Yaşam';

  @override
  String get topicTravel => '✈️ Yolculuk';

  @override
  String get topicFamily => '🏠 Aile';

  @override
  String get homeGreeting => 'Merhaba 👋';

  @override
  String homeGreetingNamed(String name) {
    return 'Merhaba, $name 👋';
  }

  @override
  String get homeSubtitle => 'Bugün fincanında ne var?';

  @override
  String get homeChooseFalci => 'Falcını Seç';

  @override
  String get homeFalcilarError => 'Falcılar yüklenemedi';

  @override
  String get homeReadMyCup => 'Falıma Baktır';

  @override
  String get homeRecentReadings => 'Son Falların';

  @override
  String get statusReady => 'Hazır';

  @override
  String get statusPreparing => 'Hazırlanıyor...';

  @override
  String get statusCupUnreadable => 'Fincan okunamadı';

  @override
  String get statusError => 'Hata';

  @override
  String get capTitle => 'Fincanını Göster';

  @override
  String get capPrepareTitle => 'Fincanını hazırla ✨';

  @override
  String get capStep1 => 'Kahveni bitir, fincanı tabağa ters kapat.';

  @override
  String get capStep2 =>
      'Birkaç dakika soğumasını bekle — telve desenini çizsin.';

  @override
  String get capStep3 => 'Fincanı aç, bol ışıkta net fotoğraflar çek.';

  @override
  String get capSlot1Title => 'Fincanın içi';

  @override
  String get capSlot1Hint => 'Telvenin göründüğü açıdan';

  @override
  String get capSlot2Title => 'Fincan yandan';

  @override
  String get capSlot2Hint => 'Kenar desenleri için';

  @override
  String get capSlot3Title => 'Tabak';

  @override
  String get capSlot3Hint => 'Tabağa yapışan telve';

  @override
  String get capTakePhoto => 'Fotoğraf çek';

  @override
  String get capChooseGallery => 'Galeriden seç';

  @override
  String get capPhotoError => 'Fotoğraf alınamadı. Kamera iznini kontrol et.';

  @override
  String get capSubmitError => 'Gönderilemedi, tekrar dene.';

  @override
  String get capChooseType => 'Fal türünü seç';

  @override
  String get capStandardTitle => 'Standart Fal';

  @override
  String get capStandardSubtitle => 'Yazılı ve kısa · 1 soru';

  @override
  String get capBadgeFree => 'Ücretsiz';

  @override
  String get capDailyUsedHint => 'Bugünkü ücretsiz hakkın kullanıldı';

  @override
  String get capPremiumTitle => 'Premium Fal';

  @override
  String get capPremiumSubtitle => 'Sesli anlatım · 3 soru · krediyle uzatılır';

  @override
  String get capBadge1Credit => '1 kredi';

  @override
  String get capNoCreditHint =>
      'Premium için kredin yok. Gönderince kredi alabilirsin.';

  @override
  String get capSendPremium => 'Premium Falımı Gönder 🔮';

  @override
  String get capSendStandard => 'Standart Falımı Gönder 📜';

  @override
  String get capRequiredPhoto => 'Fincanın içinin fotoğrafı zorunlu.';

  @override
  String get readingTitle => 'Falın';

  @override
  String get readingErrorTitle => 'Bir şeyler ters gitti';

  @override
  String get readingErrorMsg => 'Falına ulaşılamadı. Tekrar dener misin?';

  @override
  String get readingNotFoundTitle => 'Fal bulunamadı';

  @override
  String get readingNotFoundMsg => 'Bu fal kaydına ulaşılamadı.';

  @override
  String get readingRejectedTitle => 'Fincan okunamadı';

  @override
  String get readingRejectedMsg =>
      'Fotoğrafta kahve fincanı göremedim. Hakkın iade edildi.';

  @override
  String get readingRefunded => 'Fal hakkın iade edildi.';

  @override
  String get readingNewPhoto => 'Yeni Fotoğraf Çek';

  @override
  String get readingNoCreditTitle => 'Kredin bitti';

  @override
  String get readingNoCreditMsg => 'Premium fal için kredi paketlerine göz at.';

  @override
  String get readingDailyUsedTitle => 'Bugünkü ücretsiz falını kullandın';

  @override
  String get readingDailyUsedMsg =>
      'Yarın yeni bir standart fal seni bekliyor. Bugün dilersen Premium fal (sesli, 3 sorulu) baktırabilirsin.';

  @override
  String get readingGetPremium => 'Premium Fal Baktır';

  @override
  String get readingFailedTitle => 'Falcın fincana odaklanamadı';

  @override
  String get readingFailedMsg =>
      'Teknik bir sorun oldu. Harcadığın hak iade edildi; birazdan tekrar dene.';

  @override
  String get readingYourFalci => 'Falcın';

  @override
  String readingLookingAtCup(String name) {
    return '$name fincanına bakıyor';
  }

  @override
  String get readingTooLong =>
      'Normalden uzun sürüyor. Bekleyebilir ya da daha sonra \"Son Falların\" bölümünden dönebilirsin — falın hazır olunca burada olacak.';

  @override
  String get ritualPhrase1 => 'Fincanını eline aldı...';

  @override
  String get ritualPhrase2 => 'Telveler yavaş yavaş dile geliyor...';

  @override
  String get ritualPhrase3 => 'Fincanı çeviriyor, desenlere bakıyor...';

  @override
  String get ritualPhrase4 => 'Semboller belirmeye başladı...';

  @override
  String get ritualPhrase5 => 'Tabağa yapışan kısmetine bakıyor...';

  @override
  String get ritualPhrase6 => 'Son bir kez dibine bakıyor...';

  @override
  String playerStarting(String name) {
    return '\"$name\" konuşmaya başlıyor...';
  }

  @override
  String get playerVoiceMuted =>
      '🔇 Falcının sesi bugün kısık — falını okuyarak dinle:';

  @override
  String get playerAskQuestion => 'Falcına Soru Sor';

  @override
  String get playerSummary => 'Falının Özeti';

  @override
  String get playerSymbolsTitle => 'Fincanında Görünenler';

  @override
  String get playerDailyGift => 'Günün falı 🎁';

  @override
  String get playerSpeaking => 'konuşuyor';

  @override
  String get playerVoiced => 'sesli';

  @override
  String get playerPlay => 'Oynat';

  @override
  String get playerPause => 'Duraklat';

  @override
  String get sectionGeneral => 'Genel Görünüm';

  @override
  String get sectionLove => 'Aşk';

  @override
  String get sectionCareerMoney => 'Kariyer & Para';

  @override
  String get sectionNearFuture => 'Yakın Gelecek';

  @override
  String get upsellTitle => 'Premium fal';

  @override
  String get upsellBody =>
      'Falcın bu falı sesiyle anlatsın, üç soru sorabilesin — dilersen krediyle daha da uzat. Sesli deneyim Premium falda.';

  @override
  String get upsellButton => 'Premium Fal Baktır · 1 kredi';

  @override
  String get qTitle => 'Falcına Sor';

  @override
  String qRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bu fal için $count soru hakkın var',
    );
    return '$_temp0';
  }

  @override
  String get qEachExtraCredit => 'Ek her soru bir kredi';

  @override
  String get qExtraInPremium => 'Ek soru Premium falda';

  @override
  String get qEmptyHint =>
      'Mikrofona dokun, sorunu sesli sor:\n\"Aşk hayatım ne olacak?\"\n\"O iş olacak mı?\"';

  @override
  String get qThinking => 'Falcın düşünüyor...';

  @override
  String get qListening => 'Dinliyorum... bitince dokun';

  @override
  String get qTapToAsk => 'Dokun ve sor';

  @override
  String get qMicPermission =>
      'Mikrofon izni gerekli. Ayarlardan izin verebilirsin.';

  @override
  String get qErrPremiumRequired =>
      'Standart falda 1 soru hakkın var. Sesli ve 3 soru için Premium fal baktır.';

  @override
  String get qErrNoCredit =>
      'Ek soru için kredin yok. Kredi paketlerine göz at.';

  @override
  String get qErrCouldntResolve => 'Sorun çözümlenemedi, tekrar dener misin?';

  @override
  String get qErrSomething => 'Bir sorun oldu, tekrar dener misin?';

  @override
  String get payTitle => 'Kredi Al';

  @override
  String get payRestore => 'Geri Yükle';

  @override
  String get payCurrentCredits => 'Mevcut kredin';

  @override
  String get payInfoLine =>
      '1 kredi = 1 sesli fal · 3 soru hakkı dahil. Yazılı falın her gün ücretsiz.';

  @override
  String get payWatchAd => 'Reklam izle, +1 yazılı fal kazan';

  @override
  String get payTwicePerDay =>
      'Günde en fazla iki kez · sesli fal için kredi gerekir';

  @override
  String get payPacks => 'Kredi Paketleri';

  @override
  String get payComingSoon =>
      'Satın alma yakında aktif olacak. Şimdilik reklam izleyerek ve günlük ücretsiz falınla kredi kazanabilirsin.';

  @override
  String get payMostPopular => 'En popüler';

  @override
  String get payPurchaseSuccess =>
      'Satın alma başarılı! Kredilerin birazdan yüklenecek.';

  @override
  String get payPurchaseError =>
      'Satın alma tamamlanamadı, tekrar dener misin?';

  @override
  String get payAdNotReady => 'Reklam henüz hazır değil, birazdan tekrar dene.';

  @override
  String get payAdThanks =>
      'Teşekkürler! Ekstra yazılı fal hakkın birazdan hesabına geçecek.';

  @override
  String payBonusFal(int count) {
    return '+$count ekstra yazılı fal';
  }

  @override
  String payPerCredit(String price) {
    return 'kredi başına $price';
  }

  @override
  String paySubPerWeek(String price) {
    return 'haftalık $price';
  }

  @override
  String payTrialDays(int count) {
    return '$count gün ücretsiz';
  }

  @override
  String payTrialWeeks(int count) {
    return '$count hafta ücretsiz';
  }

  @override
  String payTrialMonths(int count) {
    return '$count ay ücretsiz';
  }

  @override
  String get payTrialGeneric => 'Ücretsiz deneme';

  @override
  String get payAutoRenewNotice =>
      'Abonelik otomatik yenilenir. Ücret, onayladığın anda hesabına yansır; mevcut dönemin bitmesine 24 saatten az kaldığında aynı tutarla yenilenir. Aboneliğini cihazının hesap ayarlarından istediğin zaman iptal edebilirsin.';

  @override
  String get payTerms => 'Kullanım Koşulları';

  @override
  String get payPrivacy => 'Gizlilik Politikası';

  @override
  String get payRestoreLong => 'Satın Alımları Geri Yükle';

  @override
  String get payRestoreDone => 'Aboneliğin geri yüklendi.';

  @override
  String get payRestoreNone => 'Geri yüklenecek aktif bir abonelik bulunamadı.';

  @override
  String get payRestoreError =>
      'Geri yükleme tamamlanamadı, tekrar dener misin?';

  @override
  String payPackTitle(int count) {
    return '$count Fal';
  }

  @override
  String payPackDiscount(int percent) {
    return '%$percent avantajlı';
  }

  @override
  String get paySubsTitle => 'Falcım Premium';

  @override
  String get paySubsInfo =>
      'Krediler her dönem otomatik yüklenir, reklamlar kalkar — tek seferlik paketlerden avantajlı.';

  @override
  String paySubCreditsWeek(int count) {
    return 'Haftada $count kredi';
  }

  @override
  String paySubCreditsMonth(int count) {
    return 'Ayda $count kredi';
  }

  @override
  String get paySubBestValue => 'En avantajlı';

  @override
  String get payPremiumActive => 'Premium üyesin ✨';

  @override
  String get payPremiumPerk =>
      'Aboneliğin aktif — kredilerin her dönem otomatik yükleniyor.';

  @override
  String get profTitle => 'Profil';

  @override
  String profCredits(int count) {
    return 'Kredi: $count';
  }

  @override
  String get profHistory => 'Geçmiş Falların';

  @override
  String get profEditName => 'Adını değiştir';

  @override
  String get profDeleteTitle => 'Hesabını silmek istiyor musun?';

  @override
  String get profDeleteBody =>
      'Tüm falların, fotoğrafların ve kredilerin KALICI olarak silinir. Bu işlem geri alınamaz.';

  @override
  String get profDeleteConfirm => 'Evet, sil';

  @override
  String get profDeleteError => 'Silinemedi, tekrar dene.';

  @override
  String get profDeleteAccount => 'Hesabımı Sil';

  @override
  String get profPrivacy => 'Gizlilik ve KVKK';

  @override
  String get profPrivacyBody =>
      'Fincan fotoğrafların yalnızca falını üretmek için işlenir ve 30 gün içinde sistemlerimizden silinir. Profil bilgilerin (isim, doğum tarihi, ilişki durumu) falını kişiselleştirmek için kullanılır; üçüncü taraflarla pazarlama amacıyla paylaşılmaz. Fal üretimi için fotoğraf ve profil bağlamı yapay zekâ servis sağlayıcılarımıza iletilir.\n\nUygulamayı kimliğini vermeden kullanabilirsin. Hesabını korumayı seçersen (Apple, Google ya da e-posta) adresin yalnızca hesabını tanımak ve yeni cihazda geri getirmek için saklanır; pazarlama amacıyla kullanılmaz ve üçüncü taraflarla paylaşılmaz.\n\nHesabını sildiğinde tüm verilerin kalıcı olarak silinir.\n\nYayın öncesi tam metin eklenecektir.';

  @override
  String get profEntertainment => 'Eğlence Amaçlıdır';

  @override
  String get profEntertainmentBody =>
      'Falcım\'daki tüm fallar yapay zekâ tarafından eğlence amacıyla üretilir. İçerikler sağlık, hukuk, finans ya da başka herhangi bir konuda profesyonel tavsiye değildir ve gerçek yaşam kararlarına dayanak oluşturmaz.';

  @override
  String get profLanguage => 'Dil';

  @override
  String get profChooseLanguage => 'Dil seç';

  @override
  String get histLoadError => 'Fallar yüklenemedi';

  @override
  String get histEmptyTitle => 'Henüz falın yok';

  @override
  String get histEmptySubtitle => 'İlk fincanını gönder, falcın seni bekliyor.';

  @override
  String get homeCoffeeTitle => 'Kahve Falı';

  @override
  String get homeCoffeeSub => 'Fincanındaki işaretler';

  @override
  String get homeTarotTitle => 'Tarot Falı';

  @override
  String get homeTarotSub => 'Kartların rehberliği';

  @override
  String get tarotIntroTitle => 'Tarot Falı';

  @override
  String get tarotFalciWillRead => 'senin için kartları açacak';

  @override
  String get tarotChooseSpread => 'Açılımını seç';

  @override
  String get tarotSpreadSingle => 'Günün Kartı';

  @override
  String get tarotSpreadSingleSub => 'Tek kart · günün mesajı';

  @override
  String get tarotSpreadThree => 'Üç Kart';

  @override
  String get tarotSpreadThreeSub => 'Geçmiş · Şimdi · Gelecek';

  @override
  String get tarotSpreadLove => 'Aşk Açılımı';

  @override
  String get tarotSpreadLoveSub => 'Sen · Partnerin · İlişki';

  @override
  String get tarotIntentionLabel => 'Niyetin (opsiyonel)';

  @override
  String get tarotIntentionHint =>
      'Aklındaki soruyu ya da odaklanmak istediğin konuyu yaz...';

  @override
  String tarotCardCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kart',
      one: '1 kart',
    );
    return '$_temp0';
  }

  @override
  String get tarotStartDraw => 'Kartları Karıştır';

  @override
  String get tarotDrawTitle => 'Kartlarını Seç';

  @override
  String tarotDrawInstruction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Niyetini tut ve $count kart seç',
      one: 'Niyetini tut ve tek kartını seç',
    );
    return '$_temp0';
  }

  @override
  String get tarotDrawDone => 'Kartların hazır';

  @override
  String tarotDrawProgress(int picked, int total) {
    return '$picked/$total seçildi';
  }

  @override
  String get tarotTapToPick => 'Seçmek için kartlara dokun';

  @override
  String get tarotReveal => 'Falcı Kartları Okusun';

  @override
  String tarotReadingCards(String name) {
    return '$name kartlarını açıyor';
  }

  @override
  String get tarotRitual1 => 'Kartlar niyetinle karıştırılıyor...';

  @override
  String get tarotRitual2 => 'Her kart yerini alıyor...';

  @override
  String get tarotRitual3 => 'Semboller birbiriyle konuşmaya başlıyor...';

  @override
  String get tarotRitual4 => 'Açılımının hikâyesi şekilleniyor...';

  @override
  String get tarotNewSpread => 'Yeni Açılım Yap';

  @override
  String get tarotSynthesis => 'Sentez';

  @override
  String get tarotAdvice => 'Tavsiye';

  @override
  String get tarotCardMeanings => 'Kartların';

  @override
  String get tarotReversed => 'Ters';

  @override
  String get tarotUpright => 'Düz';

  @override
  String get tarotReversedShort => 'Ters';

  @override
  String get tarotPosDay => 'Günün Kartı';

  @override
  String get tarotPosPast => 'Geçmiş';

  @override
  String get tarotPosPresent => 'Şimdi';

  @override
  String get tarotPosFuture => 'Gelecek';

  @override
  String get tarotPosYou => 'Sen';

  @override
  String get tarotPosPartner => 'Partnerin';

  @override
  String get tarotPosRelationship => 'İlişkinin gidişatı';

  @override
  String get acctTitle => 'Hesabını Koru';

  @override
  String get acctSignInTitle => 'Giriş Yap';

  @override
  String get acctProtectHeadline => 'Falların ve kredilerin bu telefona bağlı';

  @override
  String get acctProtectBody =>
      'Hesabını korursan telefonunu değiştirdiğinde ya da uygulamayı yeniden kurduğunda kredilerin ve fal geçmişin seninle gelir. Şifre yok — tek dokunuş yeter.';

  @override
  String get acctSignInHeadline => 'Hesabına dön';

  @override
  String get acctSignInBody =>
      'Daha önce koruduğun hesaba gir; kredilerin ve falların geri gelsin.';

  @override
  String get acctContinueApple => 'Apple ile devam et';

  @override
  String get acctContinueGoogle => 'Google ile devam et';

  @override
  String get acctContinueEmail => 'E-posta ile devam et';

  @override
  String get acctEmailHint => 'E-posta adresin';

  @override
  String get acctEmailPlaceholder => 'ornek@eposta.com';

  @override
  String get acctSendCode => 'Kod Gönder';

  @override
  String get acctCodeTitle => 'Kodu gir';

  @override
  String acctCodeSent(String email) {
    return '$email adresine 6 haneli bir kod gönderdik.';
  }

  @override
  String get acctCodeHint => '6 haneli kod';

  @override
  String acctCodeSecond(String email) {
    return 'Neredeyse bitti: değişikliği tamamlamak için $email adresine gelen kodu da gir.';
  }

  @override
  String get acctVerify => 'Doğrula';

  @override
  String get acctResend => 'Kodu tekrar gönder';

  @override
  String acctResendIn(int seconds) {
    return 'Kodu tekrar gönder ($seconds sn)';
  }

  @override
  String get acctChangeEmail => 'Adresi değiştir';

  @override
  String get acctHaveAccount => 'Zaten hesabım var';

  @override
  String get acctProtectInstead => 'Yeni hesap koruyacağım';

  @override
  String get acctProtectSuccess =>
      'Hesabın korundu — falların artık sana bağlı.';

  @override
  String get acctSignInSuccess => 'Hoş geldin! Hesabına döndük.';

  @override
  String get acctErrIdentityTaken =>
      'Bu hesap zaten kayıtlı. Giriş yaparak devam edebilirsin.';

  @override
  String get acctErrNoAccount =>
      'Bu adresle kayıtlı bir hesap yok. Önce hesabını koru.';

  @override
  String get acctErrNoProviderAccount =>
      'Bu hesapla açılmış bir Falcım hesabı yok. Yeni hesap koruyacaksan aşağıdan geç.';

  @override
  String get acctErrInvalidCode => 'Kod yanlış ya da süresi dolmuş.';

  @override
  String get acctErrRateLimited =>
      'Çok fazla deneme. Birkaç dakika sonra tekrar dene.';

  @override
  String get acctErrEmailInvalid => 'Geçerli bir e-posta adresi gir.';

  @override
  String get acctErrGeneric => 'Bir şeyler ters gitti, tekrar dene.';

  @override
  String get acctSwitchWarnTitle => 'Bu cihazdaki hesap kaybolacak';

  @override
  String acctSwitchWarnBody(int credits, int fortunes) {
    return 'Bu telefondaki korunmamış hesapta $credits kredi ve $fortunes fal var. Başka bir hesaba girersen bunlara bir daha ulaşamazsın.';
  }

  @override
  String get acctSwitchWarnConfirm => 'Yine de giriş yap';

  @override
  String get acctCardProtectTitle => 'Hesabını Koru';

  @override
  String get acctCardProtectSub =>
      'Kredilerin ve falların yalnızca bu telefonda';

  @override
  String get acctCardProtectedTitle => 'Hesabın korunuyor';

  @override
  String get acctCardProtectedSub => 'Falların ve kredilerin güvende';

  @override
  String get acctSignOut => 'Çıkış Yap';

  @override
  String get acctSignOutTitle => 'Çıkış yapılsın mı?';

  @override
  String get acctSignOutBody =>
      'Hesabın korunuyor; aynı yöntemle istediğin zaman geri girebilirsin.';

  @override
  String get acctAfterPurchaseTitle => 'Kredilerini koruyalım mı?';

  @override
  String get acctAfterPurchaseBody =>
      'Satın aldığın krediler şu an yalnızca bu telefonda. Hesabını korursan telefon değiştirsen de seninle gelirler.';

  @override
  String get acctLater => 'Sonra';

  @override
  String get acctProviderApple => 'Apple';

  @override
  String get acctProviderGoogle => 'Google';

  @override
  String get acctProviderEmail => 'E-posta';

  @override
  String get acctManageTitle => 'Giriş Yöntemlerin';

  @override
  String get acctManageHeadline => 'Hesabına nasıl giriyorsun?';

  @override
  String get acctManageBody =>
      'Birden fazla yöntem bağlarsan birini kaybettiğinde bile hesabına girebilirsin.';

  @override
  String get acctManageOnlyMethod => 'Tek giriş yöntemin';

  @override
  String get acctManageAdd => 'Başka bir yöntem ekle';

  @override
  String get acctManageSuccess => 'Giriş yöntemin eklendi.';

  @override
  String get acctAddEmail => 'E-posta ekle';

  @override
  String get acctChangeEmailAddress => 'E-posta adresini değiştir';

  @override
  String get acctUnlink => 'Çıkar';

  @override
  String acctUnlinkTitle(String provider) {
    return '$provider bağlantısı kaldırılsın mı?';
  }

  @override
  String get acctUnlinkBody =>
      'Bu yöntemle artık giriş yapamazsın. Diğer bağlı yöntemlerin çalışmaya devam eder.';

  @override
  String get acctUnlinkSuccess => 'Bağlantı kaldırıldı.';

  @override
  String get acctErrLastIdentity =>
      'Bu senin tek giriş yöntemin — kaldırırsan hesabına bir daha giremezsin.';

  @override
  String get disclaimer =>
      'Falcım eğlence amaçlıdır; içerikler gerçek yaşam kararlarınız için tavsiye niteliği taşımaz.';
}
