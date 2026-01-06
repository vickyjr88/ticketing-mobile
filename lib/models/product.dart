import 'event.dart';

enum ProductType { MERCH, PARKING, BEVERAGE, SNACK, OTHER }

class Product {
  final String id;
  final String eventId;
  final String name;
  final String description;
  final double price;
  final int stock;
  final String? imageUrl;
  final ProductType type;
  final bool active;
  final Event? event;

  Product({
    required this.id,
    required this.eventId,
    required this.name,
    required this.description,
    required this.price,
    required this.stock,
    this.imageUrl,
    required this.type,
    required this.active,
    this.event,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'],
      eventId: json['event_id'],
      name: json['name'],
      description: json['description'] ?? '',
      price: double.parse(json['price'].toString()),
      stock: int.parse(json['stock'].toString()),
      imageUrl: json['image_url'],
      type: _parseType(json['type']),
      active: json['active'] ?? true,
      event: json['event'] != null ? Event.fromJson(json['event']) : null,
    );
  }
}

ProductType _parseType(String? type) {
  if (type == null) return ProductType.OTHER;
  try {
    return ProductType.values.firstWhere(
      (e) => e.toString().split('.').last == type,
      orElse: () => ProductType.OTHER,
    );
  } catch (_) {
    return ProductType.OTHER;
  }
}
