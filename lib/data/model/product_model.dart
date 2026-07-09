/// Product model mapped from the Fake Store API response:
/// https://fakestoreapi.com/products
///
/// `id < 0` marks a product that was created locally (offline / local-only
/// CRUD) and never confirmed by the remote API.
class Product {
  final int id;
  final String title;
  final double price;
  final String description;
  final String category;
  final String image;
  final double rating;
  final int ratingCount;
  final bool isFavorite;
  final bool isLocalOnly;

  const Product({
    required this.id,
    required this.title,
    required this.price,
    required this.description,
    required this.category,
    required this.image,
    this.rating = 0,
    this.ratingCount = 0,
    this.isFavorite = false,
    this.isLocalOnly = false,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final ratingJson = json['rating'] as Map<String, dynamic>?;
    return Product(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id'].toString()) ?? 0,
      title: json['title']?.toString() ?? 'Untitled',
      price: (json['price'] is num)
          ? (json['price'] as num).toDouble()
          : double.tryParse(json['price']?.toString() ?? '0') ?? 0,
      description: json['description']?.toString() ?? '',
      category: json['category']?.toString() ?? 'general',
      image: json['image']?.toString() ?? '',
      rating: ratingJson != null
          ? ((ratingJson['rate'] as num?)?.toDouble() ?? 0)
          : (json['rating'] as num?)?.toDouble() ?? 0,
      ratingCount: ratingJson != null
          ? ((ratingJson['count'] as num?)?.toInt() ?? 0)
          : (json['ratingCount'] as num?)?.toInt() ?? 0,
      isFavorite: json['isFavorite'] as bool? ?? false,
      isLocalOnly: json['isLocalOnly'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'price': price,
        'description': description,
        'category': category,
        'image': image,
        'rating': {'rate': rating, 'count': ratingCount},
        'isFavorite': isFavorite,
        'isLocalOnly': isLocalOnly,
      };

  /// Payload shape the Fake Store API expects for POST/PUT (no nested
  /// rating object, no local-only bookkeeping fields).
  Map<String, dynamic> toApiPayload() => {
        'title': title,
        'price': price,
        'description': description,
        'category': category,
        'image': image,
      };

  Product copyWith({
    int? id,
    String? title,
    double? price,
    String? description,
    String? category,
    String? image,
    double? rating,
    int? ratingCount,
    bool? isFavorite,
    bool? isLocalOnly,
  }) {
    return Product(
      id: id ?? this.id,
      title: title ?? this.title,
      price: price ?? this.price,
      description: description ?? this.description,
      category: category ?? this.category,
      image: image ?? this.image,
      rating: rating ?? this.rating,
      ratingCount: ratingCount ?? this.ratingCount,
      isFavorite: isFavorite ?? this.isFavorite,
      isLocalOnly: isLocalOnly ?? this.isLocalOnly,
    );
  }
}
