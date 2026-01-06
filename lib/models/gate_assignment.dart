import 'gate.dart';
import 'event.dart';
import 'user.dart';

class GateAssignment {
  final String id;
  final String gateId;
  final String eventId;
  final String? scannerId;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Gate? gate;
  final Event? event;
  final User? scanner;

  GateAssignment({
    required this.id,
    required this.gateId,
    required this.eventId,
    this.scannerId,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.gate,
    this.event,
    this.scanner,
  });

  factory GateAssignment.fromJson(Map<String, dynamic> json) {
    return GateAssignment(
      id: json['id'] as String,
      gateId: json['gate_id'] as String,
      eventId: json['event_id'] as String,
      scannerId: json['scanner_id'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      gate: json['gate'] != null ? Gate.fromJson(json['gate']) : null,
      event: json['event'] != null ? Event.fromJson(json['event']) : null,
      scanner: json['scanner'] != null ? User.fromJson(json['scanner']) : null,
    );
  }
}
