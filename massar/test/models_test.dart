import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/model/models.dart';

void main() {
  group('OfferData', () {
    test('reads decimals sent as numbers or strings, and works out the price',
        () {
      final offer = OfferData.fromJson({
        'id': 7,
        'title': 'Lunch deal',
        'description': 'Two meals',
        'image': '/storage/offers/a.jpg',
        'discount': '20.00',
        'price': 50,
        'place_id': 3,
        'place': {'id': 3, 'name': 'Naranj', 'type': 'restaurant'},
      });

      expect(offer.discount, 20);
      expect(offer.price, 50);
      expect(offer.finalPrice, 40);
      expect(offer.saving, 10);
      expect(offer.targetPlaceId, 3);
      expect(offer.place?.name, 'Naranj');
    });

    test('a city offer has no restaurant to open', () {
      final offer = OfferData.fromJson({
        'id': 1,
        'discount': 15.5,
        'price': 0,
        'province': {'id': 9, 'name': 'Damascus'},
      });

      expect(offer.targetPlaceId, isNull);
      expect(offer.provinceId, 9);
      expect(offer.provinceName, 'Damascus');
      expect(formatNumber(offer.discount), '15.5');
    });
  });

  group('Place', () {
    test('opening hours come as "HH:mm", "HH:mm:ss" or a full date', () {
      expect(Place.fromJson({'opening_time': '9:00'}).openingTime, '09:00');
      expect(Place.fromJson({'opening_time': '22:30:00'}).openingTime, '22:30');
      expect(
        Place.fromJson({'opening_time': '2026-01-01T08:15:00.000000Z'})
            .openingTime,
        isNotNull,
      );
      expect(Place.fromJson({}).openingTime, isNull);
    });

    test('reads the rating numbers, names and missing prices', () {
      final place = Place.fromJson({
        'id': 9,
        'name': 'قصر العظم',
        'name_en': 'Azm Palace',
        'type': 'landmark',
        'description': '',
        'min_price': null,
        'max_price': null,
        'rating_avg': '4.3',
        'ratings_count': 7,
        'my_rating': 4,
        'my_comment': 'Nice',
        'address': 'Maysaloun St',
      });
      expect(place.rating, 4.3);
      expect(place.ratingsCount, 7);
      expect(place.myRating, 4);
      expect(place.myComment, 'Nice');
      expect(place.address, 'Maysaloun St');
      expect(place.nameFor(arabic: true), 'قصر العظم');
      expect(place.nameFor(arabic: false), 'Azm Palace');
      expect(place.hasPrice, isFalse);

      final old = Place.fromJson({'id': 1, 'name': 'X', 'type': 'restaurant',
          'description': '', 'rating': 3});
      expect(old.rating, 3, reason: 'older payloads only send rating');
      expect(old.ratingsCount, 0);
      expect(old.myRating, isNull);
      expect(old.nameFor(arabic: false), 'X');
    });

    test('details carry the phone number and the offers', () {
      final place = Place.fromJson({
        'id': 3,
        'name': 'Naranj',
        'type': 'restaurant',
        'phone': ' +963 11 123 ',
        'is_favorite': 1,
        'rating': '4.50',
        'min_price': '10.00',
        'max_price': 40,
        'offers': [
          {'id': 1, 'title': 'A', 'discount': 10, 'price': 20},
        ],
      });

      expect(place.phone, '+963 11 123');
      expect(place.isFavorite, isTrue);
      expect(place.rating, 4.5);
      expect(place.maxPrice, '40');
      expect(place.offers.single.finalPrice, 18);
    });
  });

  test('cities and places pick the text for the app language', () {
    final city = ProvinceData.fromJson({
      'province': {
        'id': 3,
        'name': 'دمشق',
        'name_en': 'Damascus',
        'description': 'عاصمة سوريا.',
        'description_en': 'The capital of Syria.',
        'places_count': 42,
      },
      'places': [
        {
          'id': 1,
          'name': 'نارنج',
          'type': 'restaurant',
          'description': 'مطعم.',
          'description_en': 'A restaurant.',
          'province': {'id': 3, 'name': 'دمشق', 'name_en': 'Damascus'},
        },
      ],
    });
    expect(city.nameFor(arabic: false), 'Damascus');
    expect(city.nameFor(arabic: true), 'دمشق');
    expect(city.descriptionFor(arabic: false), 'The capital of Syria.');
    expect(city.descriptionFor(arabic: true), 'عاصمة سوريا.');
    // Without its own banner line, the banner shows the description.
    expect(city.taglineFor(arabic: false), 'The capital of Syria.');
    final withLine = ProvinceData.fromJson(
        {'id': 1, 'tagline': 'سطر', 'tagline_en': 'Line'});
    expect(withLine.taglineFor(arabic: true), 'سطر');
    expect(withLine.taglineFor(arabic: false), 'Line');

    final place = city.places.single;
    expect(place.descriptionFor(arabic: false), 'A restaurant.');
    expect(place.descriptionFor(arabic: true), 'مطعم.');
    expect(place.provinceNameFor(arabic: false), 'Damascus');
    expect(place.nameFor(arabic: false), 'نارنج', reason: 'no English name');

    final old = ProvinceData.fromJson({'id': 1, 'name': 'حلب', 'description': 'x'});
    expect(old.nameFor(arabic: false), 'حلب', reason: 'falls back to Arabic');
    expect(old.descriptionFor(arabic: false), 'x');
  });

  test('ProvinceData reads the details envelope with places and offers', () {
    final province = ProvinceData.fromJson({
      'province': {'id': 9, 'name': 'Damascus', 'places_count': 2},
      'places': [
        {'id': 1, 'name': 'A'},
        {'id': 2, 'name': 'B'},
      ],
      'offers': [
        {'id': 5, 'title': 'City week', 'discount': 10, 'price': 0},
      ],
    });

    expect(province.name, 'Damascus');
    expect(province.places.length, 2);
    expect(province.offers.single.title, 'City week');
  });
}
