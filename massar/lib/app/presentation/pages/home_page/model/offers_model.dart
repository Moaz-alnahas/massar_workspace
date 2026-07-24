// offer_model.dart
class OfferModel {
  bool status;
  String message;
  List<OfferData> data;

  OfferModel({
    required this.status,
    required this.message,
    required this.data,
  });

  factory OfferModel.fromJson(Map<String, dynamic> json) => OfferModel(
        status: json['status'] ?? false,
        message: json['message'] ?? '',
        data: json['data'] != null
            ? List<OfferData>.from(
                json['data'].map((x) => OfferData.fromJson(x)))
            : [],
      );

  Map<String, dynamic> toJson() => {
        'status': status,
        'message': message,
        'data': List<dynamic>.from(data.map((x) => x.toJson())),
      };
}

class OfferData {
  int id;
  String title;
  String description;
  String image;
  int discount;
  int price;
  dynamic province; // null في حالتك
  Place place;
  DateTime createdAt;
  DateTime updatedAt;

  OfferData({
    required this.id,
    required this.title,
    required this.description,
    required this.image,
    required this.discount,
    required this.price,
    this.province,
    required this.place,
    required this.createdAt,
    required this.updatedAt,
  });

  factory OfferData.fromJson(Map<String, dynamic> json) => OfferData(
        id: json['id'],
        title: json['title'] ?? '',
        description: json['description'] ?? '',
        image: json['image'] ?? '',
        discount: json['discount'] ?? 0,
        price: json['price'] ?? 0,
        province: json['province'],
        place: json['place'] != null
            ? Place.fromJson(json['place'])
            : Place.empty(),
        createdAt: DateTime.parse(json['created_at']),
        updatedAt: DateTime.parse(json['updated_at']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'image': image,
        'discount': discount,
        'price': price,
        'province': province,
        'place': place.toJson(),
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };
}

class Place {
  int id;
  String name;
  String type;
  String description;
  List<String> images;
  String minPrice;
  String maxPrice;
  DateTime openingTime;
  DateTime closingTime;
  double rating;
  DateTime createdAt;
  DateTime updatedAt;

  Place({
    required this.id,
    required this.name,
    required this.type,
    required this.description,
    required this.images,
    required this.minPrice,
    required this.maxPrice,
    required this.openingTime,
    required this.closingTime,
    required this.rating,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Place.fromJson(Map<String, dynamic> json) => Place(
        id: json['id'],
        name: json['name'] ?? '',
        type: json['type'] ?? '',
        description: json['description'] ?? '',
        images: json['images'] != null ? List<String>.from(json['images']) : [],
        minPrice: json['min_price'] ?? '0',
        maxPrice: json['max_price'] ?? '0',
        openingTime: DateTime.parse(json['opening_time']),
        closingTime: DateTime.parse(json['closing_time']),
        rating: (json['rating'] ?? 0).toDouble(),
        createdAt: DateTime.parse(json['created_at']),
        updatedAt: DateTime.parse(json['updated_at']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'description': description,
        'images': images,
        'min_price': minPrice,
        'max_price': maxPrice,
        'opening_time': openingTime.toIso8601String(),
        'closing_time': closingTime.toIso8601String(),
        'rating': rating,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory Place.empty() => Place(
        id: 0,
        name: '',
        type: '',
        description: '',
        images: [],
        minPrice: '0',
        maxPrice: '0',
        openingTime: DateTime.now(),
        closingTime: DateTime.now(),
        rating: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
}
