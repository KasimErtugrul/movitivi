// Movitivi birim testleri — harici ağ/veritabanı gerektirmeyen saf mantık.
//
// Çalıştırma: flutter test

import 'package:flutter_test/flutter_test.dart';

import 'package:movitivi/core/utils/json_utils.dart';
import 'package:movitivi/core/utils/tmdb_image.dart';
import 'package:movitivi/data/models/media_type.dart';
import 'package:movitivi/data/models/profiles.dart';
import 'package:movitivi/features/auth/username_checker.dart';

void main() {
  group('UsernameChecker.isValid', () {
    test('geçerli kullanıcı adlarını kabul eder', () {
      expect(UsernameChecker.isValid('kasim'), isTrue);
      expect(UsernameChecker.isValid('kasim_ertugrul'), isTrue);
      expect(UsernameChecker.isValid('Abc123_'), isTrue);
      expect(UsernameChecker.isValid('  abc  '), isTrue); // trim edilir
    });

    test('veritabanı kısıtlarıyla aynı alt/üst sınırı uygular', () {
      expect(UsernameChecker.isValid('ab'), isFalse); // 2 karakter
      expect(UsernameChecker.isValid('a' * 21), isFalse); // 21 karakter
      expect(UsernameChecker.isValid('a' * 20), isTrue); // tam sınır
      expect(UsernameChecker.isValid('a' * 3), isTrue); // tam sınır
    });

    test('geçersiz karakterleri reddeder', () {
      expect(UsernameChecker.isValid('kasım'), isFalse); // Türkçe karakter
      expect(UsernameChecker.isValid('kasim ert'), isFalse); // boşluk
      expect(UsernameChecker.isValid('kasim-ert'), isFalse); // tire
      expect(UsernameChecker.isValid('kasim.ert'), isFalse); // nokta
      expect(UsernameChecker.isValid(''), isFalse);
    });
  });

  group('MediaType', () {
    test('tryParse bilinen değerleri çözer', () {
      expect(MediaType.tryParse('movie'), MediaType.movie);
      expect(MediaType.tryParse('tv'), MediaType.tv);
      expect(MediaType.tryParse('person'), MediaType.person);
    });

    test('tryParse bilinmeyen değerlerde null döner', () {
      expect(MediaType.tryParse('game'), isNull);
      expect(MediaType.tryParse(null), isNull);
      expect(MediaType.tryParse(42), isNull);
    });

    test('parse bilinmeyen değerde ArgumentError fırlatır', () {
      expect(() => MediaType.parse('game'), throwsArgumentError);
    });

    test('etiketler Türkçedir', () {
      expect(MediaType.movie.label, 'Film');
      expect(MediaType.tv.label, 'Dizi');
      expect(MediaType.person.label, 'Kişi');
    });
  });

  group('TmdbImage', () {
    test('poster adresini boyut önekiyle kurar', () {
      expect(
        TmdbImage.poster('/abc.jpg', size: 'w342'),
        'https://image.tmdb.org/t/p/w342/abc.jpg',
      );
    });

    test('varsayılan boyutlar farklıdır', () {
      expect(
        TmdbImage.profile('/p.jpg'),
        'https://image.tmdb.org/t/p/w185/p.jpg',
      );
      expect(
        TmdbImage.backdrop('/b.jpg'),
        'https://image.tmdb.org/t/p/w780/b.jpg',
      );
    });

    test('boş veya null yol için null döner', () {
      expect(TmdbImage.poster(null), isNull);
      expect(TmdbImage.poster(''), isNull);
    });
  });

  group('json_utils', () {
    test('asInt num türlerini keser', () {
      expect(asInt(3), 3);
      expect(asInt(3.7), 3);
    });

    test('asIntOrNull / asDoubleOrNull null güvenlidir', () {
      expect(asIntOrNull(null), isNull);
      expect(asIntOrNull(2.9), 2);
      expect(asDoubleOrNull(null), isNull);
      expect(asDoubleOrNull(2), 2.0);
    });

    test('asStringOrNull boşluğu null sayar', () {
      expect(asStringOrNull('  '), isNull);
      expect(asStringOrNull(null), isNull);
      expect(asStringOrNull('x'), 'x');
      expect(asStringOrNull(5), isNull); // String olmayan tür reddedilir
    });

    test('parseDate bozuk/boş değeri null sayar', () {
      expect(parseDate(''), isNull);
      expect(parseDate('not-a-date'), isNull);
      expect(parseDate('2026-01-15'), DateTime(2026, 1, 15));
    });

    test('dateToDb yalnızca tarih kısmını yazar', () {
      expect(
        dateToDb(DateTime(2026, 3, 5, 14, 30)),
        '2026-03-05',
      );
      expect(dateToDb(null), isNull);
    });

    test('escapeLike LIKE joker karakterlerini kaçırır', () {
      expect(escapeLike(r'a%b_c\d'), r'a\%b\_c\\d');
    });
  });

  group('PrivacySettings', () {
    test('varsayılanlar kapalıdır (gizlilik önceleyici)', () {
      const s = PrivacySettings();
      expect(s.showFullName, isFalse);
      expect(s.showAvatar, isFalse);
      expect(s.showLists, isFalse);
    });

    test('copyWith yalnızca verilen alanı değiştirir', () {
      const s = PrivacySettings();
      final next = s.copyWith(showAvatar: true);
      expect(next.showAvatar, isTrue);
      expect(next.showFullName, isFalse);
      expect(next.showLists, isFalse);
    });

    test('copyWith false değerini açıkça uygulayabilir', () {
      const s = PrivacySettings(showLists: true);
      expect(s.copyWith(showLists: false).showLists, isFalse);
    });
  });
}
