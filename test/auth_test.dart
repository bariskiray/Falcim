import 'package:falcim/features/auth/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// `updateUser(email:)` sonrası sunucunun döndürebileceği kullanıcı durumları.
User _user({
  String? email,
  String? newEmail,
  required bool isAnonymous,
  String? createdAt,
  String? lastSignInAt,
}) => User(
  id: 'u1',
  appMetadata: const {},
  userMetadata: const {},
  aud: 'authenticated',
  createdAt: createdAt ?? DateTime(2026).toIso8601String(),
  lastSignInAt: lastSignInAt,
  email: email,
  newEmail: newEmail,
  isAnonymous: isAnonymous,
);

void main() {
  group('authOutcomeFor — Supabase hata kodu eşlemesi', () {
    test('kimlik başka hesaba bağlıysa girişe yönlendirilir', () {
      // Bağlama akışında bu sonuç "zaten hesabın var" diyaloğunu açar;
      // yanlış eşlenirse kullanıcı genel hata görür ve hesabına dönemez.
      expect(
        authOutcomeFor(code: 'identity_already_exists'),
        AuthOutcome.identityTaken,
      );
      expect(authOutcomeFor(code: 'email_exists'), AuthOutcome.identityTaken);
    });

    test('kayıtsız adres "hesap yok" olarak ayrışır', () {
      // shouldCreateUser:false iken sunucu bu üç koddan birini döndürebilir.
      for (final code in [
        'otp_disabled',
        'user_not_found',
        'signup_disabled',
      ]) {
        expect(
          authOutcomeFor(code: code),
          AuthOutcome.noAccount,
          reason: '$code → noAccount olmalı',
        );
      }
    });

    test('süresi dolmuş kod ve kodsuz 403 aynı mesaja düşer', () {
      expect(authOutcomeFor(code: 'otp_expired'), AuthOutcome.invalidCode);
      // Yanlış kodda sunucu çoğu zaman kodsuz 403 döner.
      expect(authOutcomeFor(statusCode: '403'), AuthOutcome.invalidCode);
    });

    test('hız sınırı ayrı ele alınır', () {
      expect(
        authOutcomeFor(code: 'over_email_send_rate_limit'),
        AuthOutcome.rateLimited,
      );
      expect(
        authOutcomeFor(code: 'over_request_rate_limit'),
        AuthOutcome.rateLimited,
      );
    });

    test('manuel bağlama kapalıysa yapılandırma hatası olarak işaretlenir', () {
      expect(
        authOutcomeFor(code: 'manual_linking_disabled'),
        AuthOutcome.linkingDisabled,
      );
    });

    test('bilinmeyen kod ve 5xx genel hataya düşer', () {
      expect(authOutcomeFor(code: 'bilinmeyen_kod'), AuthOutcome.error);
      expect(authOutcomeFor(statusCode: '500'), AuthOutcome.error);
      expect(authOutcomeFor(), AuthOutcome.error);
    });

    test('403 dışındaki durum kodları invalidCode ÜRETMEZ', () {
      // 422 doğrulama hatasını "kodun yanlış" diye göstermek yanıltıcı olur.
      expect(authOutcomeFor(statusCode: '422'), AuthOutcome.error);
    });
  });

  group('isValidEmail', () {
    test('geçerli adresler kabul edilir', () {
      for (final e in [
        'a@b.co',
        'ali.veli@ornek.com.tr',
        'user+tag@mail.example.org',
        '  bosluklu@ornek.com  ', // kırpılır
      ]) {
        expect(isValidEmail(e), isTrue, reason: '$e geçerli olmalı');
      }
    });

    test('geçersiz adresler reddedilir', () {
      for (final e in [
        '',
        'duz-metin',
        '@ornek.com',
        'ali@',
        'ali@ornek', // TLD yok
        'ali@@ornek.com',
        'ali veli@ornek.com',
        'ali@ornek .com',
      ]) {
        expect(isValidEmail(e), isFalse, reason: '$e reddedilmeli');
      }
    });
  });

  group('isFreshlySignedUpUser — giriş mi, kazara kayıt mı?', () {
    // Bu bayrak hesap silmeyi tetikler; yanlış pozitif = gerçek hesabın
    // silinmesi. O yüzden her belirsizlik "hayır"a düşmelidir.
    final created = DateTime.utc(2026, 3, 1, 12);

    test('aynı anda doğup giriş yapan kullanıcı YENİ sayılır', () {
      // signInWithIdToken kayıtsız kimlik için kullanıcı AÇAR: iki damga da
      // aynı ana düşer.
      final u = _user(
        isAnonymous: false,
        createdAt: created.toIso8601String(),
        lastSignInAt: created
            .add(const Duration(milliseconds: 120))
            .toIso8601String(),
      );
      expect(isFreshlySignedUpUser(u), isTrue);
    });

    test('eski hesaba dönen kullanıcı YENİ sayılmaz', () {
      final u = _user(
        isAnonymous: false,
        createdAt: created.toIso8601String(),
        lastSignInAt: created.add(const Duration(days: 40)).toIso8601String(),
      );
      expect(isFreshlySignedUpUser(u), isFalse);
    });

    test('anonim doğup sonradan kimlik bağlamış hesap da korunur', () {
      // created_at anonim oturumun doğduğu andır; bağlama onu değiştirmez.
      final u = _user(
        isAnonymous: false,
        createdAt: created.toIso8601String(),
        lastSignInAt: created.add(const Duration(hours: 3)).toIso8601String(),
      );
      expect(isFreshlySignedUpUser(u), isFalse);
    });

    test('damga eksik ya da bozuksa hesaba DOKUNULMAZ', () {
      expect(
        isFreshlySignedUpUser(_user(isAnonymous: false)),
        isFalse,
        reason: 'last_sign_in_at yoksa karar verilemez',
      );
      expect(
        isFreshlySignedUpUser(
          _user(
            isAnonymous: false,
            createdAt: 'bozuk-tarih',
            lastSignInAt: 'bozuk-tarih',
          ),
        ),
        isFalse,
      );
    });
  });

  group('isEmailChangePending — ikinci kod gerekiyor mu?', () {
    test('bekleyen adres varsa değişiklik BİTMEMİŞTİR', () {
      // double_confirm_changes açıkken ilk kod doğrulanınca new_email dolu
      // kalır; burada "başarılı" demek adresi değişmemiş bırakırdı.
      final u = _user(
        email: 'eski@ornek.com',
        newEmail: 'yeni@ornek.com',
        isAnonymous: false,
      );
      expect(isEmailChangePending(u), isTrue);
    });

    test('bekleyen adres yoksa değişiklik tamamlanmıştır', () {
      final u = _user(email: 'yeni@ornek.com', isAnonymous: false);
      expect(isEmailChangePending(u), isFalse);
      expect(
        isEmailChangePending(
          _user(email: 'yeni@ornek.com', newEmail: '', isAnonymous: false),
        ),
        isFalse,
      );
    });

    test('kullanıcı yoksa bekleyen değişiklik de yoktur', () {
      expect(isEmailChangePending(null), isFalse);
    });
  });

  group('isEmailLinkSettled — kod adımı gerekli mi?', () {
    const target = 'kullanici@ornek.com';

    test('onay KAPALI: adres anında bağlandı → kod adımı ATLANIR', () {
      // GoTrue MAILER_AUTOCONFIRM: kod ne üretilir ne gönderilir. Kod ekranı
      // açılırsa kullanıcı hiç gelmeyecek bir e-postayı bekler.
      final u = _user(email: target, isAnonymous: false);
      expect(isEmailLinkSettled(u, target), isTrue);
    });

    test('onay AÇIK: bekleyen değişiklik var → kod adımına geçilir', () {
      // Falcım'ın doğru yapılandırması: kullanıcı anonim KALIR, newEmail dolar.
      final u = _user(email: '', newEmail: target, isAnonymous: true);
      expect(isEmailLinkSettled(u, target), isFalse);
    });

    test('anonim kullanıcı hiçbir koşulda "bitti" sayılmaz', () {
      final u = _user(email: target, isAnonymous: true);
      expect(isEmailLinkSettled(u, target), isFalse);
    });

    test('adres eşleşmiyorsa bitmiş sayılmaz', () {
      // Eski bir adres hâlâ bağlıyken yenisi onay bekliyor olabilir.
      final u = _user(email: 'eski@ornek.com', isAnonymous: false);
      expect(isEmailLinkSettled(u, target), isFalse);
    });

    test('büyük/küçük harf ve boşluk farkı bitmiş saymayı engellemez', () {
      final u = _user(email: 'Kullanici@Ornek.COM', isAnonymous: false);
      expect(isEmailLinkSettled(u, '  kullanici@ornek.com '), isTrue);
    });

    test('boş/eksik kullanıcı bitmiş sayılmaz', () {
      expect(isEmailLinkSettled(null, target), isFalse);
      expect(isEmailLinkSettled(_user(isAnonymous: false), target), isFalse);
      expect(
        isEmailLinkSettled(_user(email: '', isAnonymous: false), target),
        isFalse,
      );
    });
  });

  group('AnonAccountValue — giriş öncesi uyarı eşiği', () {
    test('yeni kullanıcı (yalnız hoş geldin kredisi) uyarı ÜRETMEZ', () {
      // Hiçbir şey yapmamış kullanıcıyı korkutucu bir diyalogla karşılamak
      // dönüşümü kırar; kaybedilecek gerçek bir değer yok.
      const v = AnonAccountValue(credits: 1, bonusFreeFal: 0, fortunes: 0);
      expect(v.isWorthWarning, isFalse);
    });

    test('boş hesap uyarı üretmez', () {
      expect(const AnonAccountValue.empty().isWorthWarning, isFalse);
    });

    test('satın alınmış kredi uyarı üretir', () {
      const v = AnonAccountValue(credits: 2, bonusFreeFal: 0, fortunes: 0);
      expect(v.isWorthWarning, isTrue);
    });

    test('kredisi harcanmış ama falı olan kullanıcı uyarı üretir', () {
      // Kredi 0 olsa da fal geçmişi kaybedilecek bir değerdir.
      const v = AnonAccountValue(credits: 0, bonusFreeFal: 0, fortunes: 3);
      expect(v.isWorthWarning, isTrue);
    });

    test('reklamla kazanılmış hak tek başına uyarı üretir', () {
      const v = AnonAccountValue(credits: 1, bonusFreeFal: 1, fortunes: 0);
      expect(v.isWorthWarning, isTrue);
    });
  });
}
