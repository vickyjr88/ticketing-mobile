class Event {
  final String id;
  final String title;
  final String description;
  final String venue;
  final DateTime startDate;
  final DateTime endDate;
  final String? bannerImageUrl;
  final String status;
  final bool lotteryEnabled;
  final DateTime? lotteryDrawDate;
  final List<TicketTier>? ticketTiers;

  Event({
    required this.id,
    required this.title,
    required this.description,
    required this.venue,
    required this.startDate,
    required this.endDate,
    this.bannerImageUrl,
    required this.status,
    required this.lotteryEnabled,
    this.lotteryDrawDate,
    this.ticketTiers,
  });

  factory Event.fromJson(Map<String, dynamic> json) {
    return Event(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      venue: json['venue'] ?? '',
      startDate: DateTime.parse(json['start_date']),
      endDate: DateTime.parse(json['end_date']),
      bannerImageUrl: json['banner_image_url'],
      status: json['status'] ?? 'DRAFT',
      lotteryEnabled: json['lottery_enabled'] ?? false,
      lotteryDrawDate: json['lottery_draw_date'] != null
          ? DateTime.parse(json['lottery_draw_date'])
          : null,
      ticketTiers: json['ticket_tiers'] != null
          ? (json['ticket_tiers'] as List)
              .map((t) => TicketTier.fromJson(t))
              .toList()
          : null,
    );
  }
}

class TicketTier {
  final String id;
  final String name;
  final String category;
  final double price;
  final int ticketsPerUnit;
  final int initialQuantity;
  final int remainingQuantity;
  final int maxQtyPerOrder;
  final bool isActive;

  TicketTier({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.ticketsPerUnit,
    required this.initialQuantity,
    required this.remainingQuantity,
    required this.maxQtyPerOrder,
    required this.isActive,
  });

  factory TicketTier.fromJson(Map<String, dynamic> json) {
    return TicketTier(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      category: json['category'] ?? 'REGULAR',
      price: _parsePrice(json['price']),
      ticketsPerUnit: json['tickets_per_unit'] ?? 1,
      initialQuantity: json['initial_quantity'] ?? 0,
      remainingQuantity: json['remaining_quantity'] ?? 0,
      maxQtyPerOrder: json['max_qty_per_order'] ?? 1,
      isActive: json['is_active'] ?? true,
    );
  }

  static double _parsePrice(dynamic price) {
    if (price == null) return 0.0;
    if (price is double) return price;
    if (price is int) return price.toDouble();
    if (price is String) return double.tryParse(price) ?? 0.0;
    return 0.0;
  }

  int get soldQuantity => initialQuantity - remainingQuantity;
  double get soldPercentage => initialQuantity > 0 
      ? (soldQuantity / initialQuantity) * 100 
      : 0;
}
