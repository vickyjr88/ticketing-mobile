class Ticket {
  final String id;
  final String qrHash;
  final String eventId;
  final String eventTitle;
  final String? userName;
  final String? userEmail;
  final bool isCheckedIn;
  final DateTime? checkedInAt;
  final String? checkedInBy;
  final String? status;
  final String? type;

  Ticket({
    required this.id,
    required this.qrHash,
    required this.eventId,
    required this.eventTitle,
    this.userName,
    this.userEmail,
    required this.isCheckedIn,
    this.checkedInAt,
    this.checkedInBy,
    this.status,
    this.type,
  });

  factory Ticket.fromJson(Map<String, dynamic> json) {
    return Ticket(
      id: json['id'] ?? '',
      qrHash: json['qr_hash'] ?? '',
      eventId: json['event_id'] ?? '',
      eventTitle: json['event']?['title'] ?? 'Unknown Event',
      userName: json['user']?['first_name'] != null && json['user']?['last_name'] != null
          ? '${json['user']['first_name']} ${json['user']['last_name']}'
          : null,
      userEmail: json['user']?['email'],
      isCheckedIn: json['is_checked_in'] ?? false,
      checkedInAt: json['checked_in_at'] != null
          ? DateTime.parse(json['checked_in_at'])
          : null,
      checkedInBy: json['checked_in_by'],
      status: json['status'],
      type: json['type'],
    );
  }
}

class CheckInResponse {
  final bool success;
  final String message;
  final Ticket? ticket;

  CheckInResponse({
    required this.success,
    required this.message,
    this.ticket,
  });

  factory CheckInResponse.fromJson(Map<String, dynamic> json) {
    return CheckInResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      ticket: json['ticket'] != null ? Ticket.fromJson(json['ticket']) : null,
    );
  }
}
