class Order {
  final String id;
  final String userId;
  final String eventId;
  final String eventTitle;
  final String? userName;
  final String? userEmail;
  final double totalAmount;
  final String status;
  final String paymentStatus;
  final String? paymentProvider;
  final DateTime createdAt;
  final List<OrderItem>? items;

  Order({
    required this.id,
    required this.userId,
    required this.eventId,
    required this.eventTitle,
    this.userName,
    this.userEmail,
    required this.totalAmount,
    required this.status,
    required this.paymentStatus,
    this.paymentProvider,
    required this.createdAt,
    this.items,
    this.paymentPlan,
  });

  final Map<String, dynamic>? paymentPlan;

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      eventId: json['event_id'] ?? '',
      eventTitle: json['event']?['title'] ?? 'Unknown Event',
      userName: json['user']?['first_name'] != null && json['user']?['last_name'] != null
          ? '${json['user']['first_name']} ${json['user']['last_name']}'
          : null,
      userEmail: json['user']?['email'],
      totalAmount: double.tryParse(json['total_amount']?.toString() ?? '0') ?? 0.0,
      status: json['status'] ?? 'PENDING',
      paymentStatus: json['payment_status'] ?? 'PENDING',
      paymentProvider: json['payment_provider'],
      createdAt: DateTime.parse(json['created_at']),
      items: json['items'] != null
          ? (json['items'] as List).map((i) => OrderItem.fromJson(i)).toList()
          : null,
      paymentPlan: json['layaway_plan'],
    );
  }

  String get statusDisplay {
    switch (status) {
      case 'COMPLETED':
        return 'Completed';
      case 'PENDING':
        return 'Pending';
      case 'CANCELLED':
        return 'Cancelled';
      default:
        return status;
    }
  }

  String get paymentStatusDisplay {
    switch (paymentStatus) {
      case 'PAID':
        return 'Paid';
      case 'PENDING':
        return 'Pending';
      case 'FAILED':
        return 'Failed';
      default:
        return paymentStatus;
    }
  }
}

class OrderItem {
  final String id;
  final String tierName;
  final int quantity;
  final double unitPrice;
  final double subtotal;

  OrderItem({
    required this.id,
    required this.tierName,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['id'] ?? '',
      tierName: json['ticket_tier']?['name'] ?? 'Unknown Tier',
      quantity: json['quantity'] ?? 0,
      unitPrice: double.tryParse(json['unit_price']?.toString() ?? '0') ?? 0.0,
      subtotal: double.tryParse(json['subtotal']?.toString() ?? '0') ?? 0.0,
    );
  }
}
