import 'dart:math';

import 'package:flutter/material.dart';

import 'theme.dart';

/// Tarot açılım türü. `id`'ler backend ile aynı (single/three_card/love).
enum TarotSpread { single, threeCard, love }

extension TarotSpreadX on TarotSpread {
  String get id => switch (this) {
    TarotSpread.single => 'single',
    TarotSpread.threeCard => 'three_card',
    TarotSpread.love => 'love',
  };

  int get cardCount => switch (this) {
    TarotSpread.single => 1,
    TarotSpread.threeCard => 3,
    TarotSpread.love => 3,
  };

  static TarotSpread fromId(String? id) => switch (id) {
    'single' => TarotSpread.single,
    'love' => TarotSpread.love,
    _ => TarotSpread.threeCard,
  };
}

/// Bir Majör Arkana kartının görsel ve gösterim verisi.
/// Anlam yorumları backend'de (Claude) üretilir; burada yalnız kimlik + görsel.
@immutable
class TarotCard {
  const TarotCard({
    required this.id,
    required this.number,
    required this.nameTr,
    required this.nameEn,
    required this.icon,
    required this.hue,
  });

  /// backend ile aynı snake_case kimlik (ör. 'the_star').
  final String id;

  /// Majör Arkana numarası 0–21.
  final int number;
  final String nameTr;
  final String nameEn;

  /// Görsel yüklenemezse kullanılan yedek amblem (bkz. [asset]).
  final IconData icon;

  /// Kart yüzüne çok hafif vuran, palet içi mücevher tonu.
  final Color hue;

  String name(String langCode) => langCode == 'en' ? nameEn : nameTr;

  /// Kartın illüstrasyonu: Rider–Waite–Smith (1909, kamu malı) taraması.
  /// Dosya adı kart kimliğiyle aynı; bkz. `assets/tarot/README.md`.
  String get asset => 'assets/tarot/$id.webp';

  /// Roma rakamı (0 için "0").
  String get roman => _roman(number);
}

// Palet içi kısıtlı mücevher tonları (kart yüzünde yalnız fısıltı halinde kullanılır).
const _gold = FalcimColors.gold;
const _lilac = FalcimColors.lilac;
const _rose = Color(0xFFC98B8B);
const _teal = Color(0xFF7FB0A8);
const _amber = Color(0xFFD89A57);
const _sky = Color(0xFF8BA6C9);

/// 22 Majör Arkana. Amblemler Material vektör ikonları (marka ikonografi
/// disipliniyle uyumlu); ölüm/kule gibi kartlarda bile mecazi, dingin semboller.
const List<TarotCard> tarotDeck = [
  TarotCard(
    id: 'the_fool',
    number: 0,
    nameTr: 'Deli',
    nameEn: 'The Fool',
    icon: Icons.explore_outlined,
    hue: _lilac,
  ),
  TarotCard(
    id: 'the_magician',
    number: 1,
    nameTr: 'Büyücü',
    nameEn: 'The Magician',
    icon: Icons.auto_fix_high,
    hue: _gold,
  ),
  TarotCard(
    id: 'the_high_priestess',
    number: 2,
    nameTr: 'Azize',
    nameEn: 'The High Priestess',
    icon: Icons.menu_book_outlined,
    hue: _lilac,
  ),
  TarotCard(
    id: 'the_empress',
    number: 3,
    nameTr: 'İmparatoriçe',
    nameEn: 'The Empress',
    icon: Icons.local_florist_outlined,
    hue: _rose,
  ),
  TarotCard(
    id: 'the_emperor',
    number: 4,
    nameTr: 'İmparator',
    nameEn: 'The Emperor',
    icon: Icons.shield_outlined,
    hue: _amber,
  ),
  TarotCard(
    id: 'the_hierophant',
    number: 5,
    nameTr: 'Aziz',
    nameEn: 'The Hierophant',
    icon: Icons.account_balance_outlined,
    hue: _gold,
  ),
  TarotCard(
    id: 'the_lovers',
    number: 6,
    nameTr: 'Aşıklar',
    nameEn: 'The Lovers',
    icon: Icons.favorite_border,
    hue: _rose,
  ),
  TarotCard(
    id: 'the_chariot',
    number: 7,
    nameTr: 'Savaş Arabası',
    nameEn: 'The Chariot',
    icon: Icons.flag_outlined,
    hue: _sky,
  ),
  TarotCard(
    id: 'strength',
    number: 8,
    nameTr: 'Güç',
    nameEn: 'Strength',
    icon: Icons.all_inclusive,
    hue: _amber,
  ),
  TarotCard(
    id: 'the_hermit',
    number: 9,
    nameTr: 'Ermiş',
    nameEn: 'The Hermit',
    icon: Icons.wb_incandescent_outlined,
    hue: _gold,
  ),
  TarotCard(
    id: 'wheel_of_fortune',
    number: 10,
    nameTr: 'Kader Çarkı',
    nameEn: 'Wheel of Fortune',
    icon: Icons.autorenew,
    hue: _teal,
  ),
  TarotCard(
    id: 'justice',
    number: 11,
    nameTr: 'Adalet',
    nameEn: 'Justice',
    icon: Icons.balance,
    hue: _sky,
  ),
  TarotCard(
    id: 'the_hanged_man',
    number: 12,
    nameTr: 'Asılan Adam',
    nameEn: 'The Hanged Man',
    icon: Icons.hourglass_empty,
    hue: _lilac,
  ),
  TarotCard(
    id: 'death',
    number: 13,
    nameTr: 'Ölüm',
    nameEn: 'Death',
    icon: Icons.eco_outlined,
    hue: _teal,
  ),
  TarotCard(
    id: 'temperance',
    number: 14,
    nameTr: 'Denge',
    nameEn: 'Temperance',
    icon: Icons.water_drop_outlined,
    hue: _teal,
  ),
  TarotCard(
    id: 'the_devil',
    number: 15,
    nameTr: 'Şeytan',
    nameEn: 'The Devil',
    icon: Icons.link,
    hue: _amber,
  ),
  TarotCard(
    id: 'the_tower',
    number: 16,
    nameTr: 'Kule',
    nameEn: 'The Tower',
    icon: Icons.bolt_outlined,
    hue: _rose,
  ),
  TarotCard(
    id: 'the_star',
    number: 17,
    nameTr: 'Yıldız',
    nameEn: 'The Star',
    icon: Icons.star_border_rounded,
    hue: _sky,
  ),
  TarotCard(
    id: 'the_moon',
    number: 18,
    nameTr: 'Ay',
    nameEn: 'The Moon',
    icon: Icons.dark_mode_outlined,
    hue: _lilac,
  ),
  TarotCard(
    id: 'the_sun',
    number: 19,
    nameTr: 'Güneş',
    nameEn: 'The Sun',
    icon: Icons.wb_sunny_outlined,
    hue: _gold,
  ),
  TarotCard(
    id: 'judgement',
    number: 20,
    nameTr: 'Mahkeme',
    nameEn: 'Judgement',
    icon: Icons.campaign_outlined,
    hue: _gold,
  ),
  TarotCard(
    id: 'the_world',
    number: 21,
    nameTr: 'Dünya',
    nameEn: 'The World',
    icon: Icons.public,
    hue: _teal,
  ),
];

/// id → kart (görsel arama).
final Map<String, TarotCard> tarotCardById = {
  for (final c in tarotDeck) c.id: c,
};

/// Deste kimliği bilinmiyorsa güvenli varsayılan (nadir; veri drift'ine karşı).
TarotCard tarotCardOrFallback(String id) =>
    tarotCardById[id] ??
    const TarotCard(
      id: 'the_star',
      number: 17,
      nameTr: 'Yıldız',
      nameEn: 'The Star',
      icon: Icons.star_border_rounded,
      hue: _sky,
    );

/// Bir açılım için desteyi karıştırıp [count] kart çeker; her kartın düz/ters
/// oluşu da rastgeledir (ritüelin rastgeleliği tamamen istemcide gerçekleşir).
List<({TarotCard card, bool reversed})> drawTarot(int count, {Random? random}) {
  final rng = random ?? Random.secure();
  final pool = List<TarotCard>.of(tarotDeck)..shuffle(rng);
  return [
    for (final c in pool.take(count)) (card: c, reversed: rng.nextBool()),
  ];
}

String _roman(int n) {
  if (n == 0) return '0';
  const table = [(10, 'X'), (9, 'IX'), (5, 'V'), (4, 'IV'), (1, 'I')];
  final buf = StringBuffer();
  var v = n;
  for (final (value, sym) in table) {
    while (v >= value) {
      buf.write(sym);
      v -= value;
    }
  }
  return buf.toString();
}
