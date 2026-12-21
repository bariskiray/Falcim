import 'package:falcim/core/models/fortune.dart';
import 'package:flutter_test/flutter_test.dart';

/// Sunucudan gelen bir fal satırının en yalın hâli.
Map<String, dynamic> _row({
  String kind = 'coffee',
  List<dynamic>? cards,
  Map<String, dynamic>? falJson,
}) => {
  'id': 'f1',
  'falci_id': 'zuhal',
  'status': 'ready',
  'kind': kind,
  'cards': cards,
  'fal_json': falJson,
  'created_at': DateTime(2026, 8).toIso8601String(),
};

void main() {
  group('Fortune.fromJson', () {
    // Kahve falında `cards` sütunu NULL gelir. Sabit boş liste üzerinde
    // sort() çağrılırsa UnsupportedError atar ve fal ekranı da geçmiş de
    // hiç açılmaz — üretilen fal kullanıcıya ulaşmaz, kredi boşa gider.
    test('kartsız (kahve) fal parse edilir', () {
      final fortune = Fortune.fromJson(_row());

      expect(fortune.kind, 'coffee');
      expect(fortune.tarotCards, isEmpty);
    });

    test('kahve falının içeriği okunur', () {
      final fortune = Fortune.fromJson(
        _row(
          falJson: {
            'bolumler': {'genel': 'Fincanında yolculuk var.'},
            'semboller': [
              {'sembol': 'Yol', 'konum': 'Tabakta', 'anlam': 'Yeni başlangıç'},
            ],
            'tts_metni': 'Merhaba Ayse.',
          },
        ),
      );

      expect(fortune.bolumler?.genel, 'Fincanında yolculuk var.');
      expect(fortune.symbols.single.sembol, 'Yol');
      expect(fortune.ttsMetni, 'Merhaba Ayse.');
    });

    test('tarot kartları açılımdaki sıraya dizilir', () {
      final fortune = Fortune.fromJson(
        _row(
          kind: 'tarot',
          cards: [
            {'id': 'the_star', 'reversed': false, 'pos': 2},
            {'id': 'the_moon', 'reversed': true, 'pos': 0},
            {'id': 'the_sun', 'reversed': false, 'pos': 1},
          ],
        ),
      );

      expect(
        fortune.tarotCards.map((c) => c.id),
        ['the_moon', 'the_sun', 'the_star'],
      );
    });
  });
}
