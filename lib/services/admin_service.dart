import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../api/api_client.dart';
import '../models/event.dart';
import '../models/order.dart';
import '../models/user.dart';
import '../models/gate.dart';
import '../models/gate_assignment.dart';
import '../models/paginated_response.dart';

class AdminService extends ChangeNotifier {
  final ApiClient _apiClient;
  
  Map<String, dynamic>? _stats;
  List<Event> _events = [];
  List<Order> _orders = [];
  List<User> _users = [];
  bool _isLoading = false;

  AdminService(this._apiClient);

  Map<String, dynamic>? get stats => _stats;
  List<Event> get events => _events;
  List<Order> get orders => _orders;
  List<User> get users => _users;
  bool get isLoading => _isLoading;

  // Dashboard Stats
  Future<void> fetchStats() async {
    try {
      _isLoading = true;
      notifyListeners();

      final response = await _apiClient.client.get('/admin/stats');
      _stats = response.data;
    } catch (e) {
      debugPrint('Error fetching stats: $e');
      _stats = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Events Management
  Future<void> fetchEvents({String? status}) async {
    try {
      _isLoading = true;
      notifyListeners();

      final queryParams = status != null ? '?status=$status' : '';
      final response = await _apiClient.client.get('/events$queryParams');
      
      _events = (response.data as List)
          .map((e) => Event.fromJson(e))
          .toList();
    } catch (e) {
      debugPrint('Error fetching events: $e');
      _events = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Event?> fetchEventDetails(String eventId) async {
    try {
      final response = await _apiClient.client.get('/events/$eventId');
      return Event.fromJson(response.data);
    } catch (e) {
      debugPrint('Error fetching event details: $e');
      return null;
    }
  }

  // Orders Management
  Future<void> fetchOrders({
    String? status,
    String? paymentStatus,
    String? eventId,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final queryParams = <String, String>{};
      if (status != null) queryParams['status'] = status;
      if (paymentStatus != null) queryParams['payment_status'] = paymentStatus;
      if (eventId != null) queryParams['event_id'] = eventId;

      final response = await _apiClient.client.get(
        '/admin/orders',
        queryParameters: queryParams,
      );
      
      _orders = (response.data['orders'] as List)
          .map((o) => Order.fromJson(o))
          .toList();
    } catch (e) {
      debugPrint('Error fetching orders: $e');
      _orders = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Order?> fetchOrderDetails(String orderId) async {
    try {
      final response = await _apiClient.client.get('/orders/$orderId');
      return Order.fromJson(response.data);
    } catch (e) {
      debugPrint('Error fetching order details: $e');
      return null;
    }
  }

  // Users Management
  Future<void> fetchUsers({String? role, bool? isActive}) async {
    try {
      _isLoading = true;
      notifyListeners();

      final queryParams = <String, String>{};
      if (role != null) queryParams['role'] = role;
      if (isActive != null) queryParams['is_active'] = isActive.toString();

      final response = await _apiClient.client.get(
        '/admin/users',
        queryParameters: queryParams,
      );
      
      _users = (response.data['users'] as List)
          .map((u) => User.fromJson(u))
          .toList();
    } catch (e) {
      debugPrint('Error fetching users: $e');
      _users = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateUserRole(String userId, String role) async {
    try {
      await _apiClient.client.patch(
        '/admin/users/$userId/role',
        data: {'role': role},
      );
      return true;
    } catch (e) {
      debugPrint('Error updating user role: $e');
      return false;
    }
  }

  Future<bool> updateUserStatus(String userId, bool isActive) async {
    try {
      await _apiClient.client.patch(
        '/admin/users/$userId/status',
        data: {'is_active': isActive},
      );
      return true;
    } catch (e) {
      debugPrint('Error updating user status: $e');
      return false;
    }
  }

  // Admin Event Management
  // Fetch ALL events (admin only - includes all creators and statuses)
  Future<PaginatedResponse<Event>> fetchAllEventsPaginated({String? status, int page = 1, int limit = 20}) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'limit': limit,
      };
      if (status != null) queryParams['status'] = status;
      
      final response = await _apiClient.client.get('/events/admin/all', queryParameters: queryParams);
      
      if (PaginatedResponse.isPaginatedResponse(response.data)) {
        return PaginatedResponse.fromJson(response.data, (json) => Event.fromJson(json));
      } else {
        final events = (response.data as List).map((e) => Event.fromJson(e)).toList();
        return PaginatedResponse(
          data: events,
          meta: PaginationMeta(
            total: events.length,
            page: 1,
            limit: events.length,
            totalPages: 1,
            hasNextPage: false,
            hasPrevPage: false,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error fetching all events: $e');
      return PaginatedResponse(
        data: [],
        meta: PaginationMeta.empty(),
      );
    }
  }

  // Legacy method - builds full list if possible or just first page
  Future<void> fetchAllEvents({String? status}) async {
    try {
      _isLoading = true;
      notifyListeners();

      final result = await fetchAllEventsPaginated(status: status, limit: 100);
      _events = result.data;
    } catch (e) {
      debugPrint('Error fetching all events: $e');
      _events = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Update event status (admin only)
  // Update event status (admin only)
  Future<bool> updateEventStatus(String eventId, String status) async {
    try {
      await _apiClient.client.put(
        '/events/admin/$eventId/status',
        data: {'status': status},
      );
      return true;
    } catch (e) {
      debugPrint('Error updating event status: $e');
      return false;
    }
  }

  // Update event details (admin only)
  Future<bool> updateEvent(String eventId, Map<String, dynamic> data) async {
    try {
      await _apiClient.client.put('/events/$eventId', data: data);
      return true;
    } catch (e) {
      debugPrint('Error updating event: $e');
      return false;
    }
  }

  // Delete event (admin only)
  Future<bool> deleteEvent(String eventId) async {
    try {
      await _apiClient.client.delete('/events/admin/$eventId');
      return true;
    } catch (e) {
      debugPrint('Error deleting event: $e');
      return false;
    }
  }

  // Lottery Management
  Future<Map<String, dynamic>?> fetchLotteryStats(String eventId) async {
    try {
      final response = await _apiClient.client.get('/lottery/event/$eventId/stats');
      return response.data;
    } catch (e) {
      debugPrint('Error fetching lottery stats: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> fetchLotteryEntries(String eventId) async {
    try {
      final response = await _apiClient.client.get('/lottery/event/$eventId/entries');
      return (response.data as List).cast<Map<String, dynamic>>();
    } catch (e) {
      debugPrint('Error fetching lottery entries: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> fetchLotteryWinners(String eventId) async {
    try {
      final response = await _apiClient.client.get('/lottery/event/$eventId/winners');
      return (response.data as List).cast<Map<String, dynamic>>();
    } catch (e) {
      debugPrint('Error fetching lottery winners: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> runLotteryDraw(String eventId) async {
    try {
      final response = await _apiClient.client.post('/lottery/draw/$eventId');
      return response.data;
    } catch (e) {
      debugPrint('Error running lottery draw: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> fetchGateStats(String eventId) async {
    try {
      final response = await _apiClient.client.get('/tickets/scanner/stats/$eventId');
      return List<Map<String, dynamic>>.from(response.data);
    } catch (e) {
      debugPrint('Error fetching gate stats: $e');
      return [];
    }
  }

  Future<bool> allocateTicketManually(String eventId, String email) async {
    try {
      await _apiClient.client.post(
        '/lottery/allocate/$eventId',
        data: {'email': email},
      );
      return true;
    } catch (e) {
      debugPrint('Error allocating ticket manually: $e');
      return false;
    }
  }

  Future<bool> issueComplimentaryTicket({
    required String eventId,
    required String tierId,
    required String email,
    required int quantity,
  }) async {
    try {
      await _apiClient.client.post(
        '/tickets/issue-complimentary',
        data: {
          'eventId': eventId,
          'tierId': tierId,
          'email': email,
          'quantity': quantity,
        },
      );
      return true;
    } catch (e) {
      debugPrint('Error issuing complimentary ticket: $e');
      return false;
    }
  }

  // ==================== GATE MANAGEMENT ====================

  // Fetch all gates with stats
  Future<List<Gate>> fetchGates({bool includeInactive = false}) async {
    try {
      final response = await _apiClient.client.get(
        '/gates/with-stats',
        queryParameters: includeInactive ? {'includeInactive': 'true'} : null,
      );
      return (response.data as List).map((g) => Gate.fromJson(g)).toList();
    } catch (e) {
      debugPrint('Error fetching gates: $e');
      return [];
    }
  }

  // Get single gate
  Future<Gate?> fetchGate(String gateId) async {
    try {
      final response = await _apiClient.client.get('/gates/$gateId');
      return Gate.fromJson(response.data);
    } catch (e) {
      debugPrint('Error fetching gate: $e');
      return null;
    }
  }

  // Create gate
  Future<Gate?> createGate({
    required String name,
    String? description,
    bool isActive = true,
  }) async {
    try {
      final response = await _apiClient.client.post(
        '/gates',
        data: {
          'name': name,
          'description': description,
          'is_active': isActive,
        },
      );
      return Gate.fromJson(response.data);
    } catch (e) {
      debugPrint('Error creating gate: $e');
      return null;
    }
  }

  // Update gate
  Future<bool> updateGate(String gateId, {
    String? name,
    String? description,
    bool? isActive,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (name != null) data['name'] = name;
      if (description != null) data['description'] = description;
      if (isActive != null) data['is_active'] = isActive;

      await _apiClient.client.put('/gates/$gateId', data: data);
      return true;
    } catch (e) {
      debugPrint('Error updating gate: $e');
      return false;
    }
  }

  // Delete gate
  Future<bool> deleteGate(String gateId) async {
    try {
      await _apiClient.client.delete('/gates/$gateId');
      return true;
    } catch (e) {
      debugPrint('Error deleting gate: $e');
      return false;
    }
  }

  // ==================== GATE ASSIGNMENTS ====================

  // Get gates assigned to an event
  Future<List<GateAssignment>> fetchEventGates(String eventId) async {
    try {
      final response = await _apiClient.client.get('/gates/event/$eventId');
      return (response.data as List)
          .map((a) => GateAssignment.fromJson(a))
          .toList();
    } catch (e) {
      debugPrint('Error fetching event gates: $e');
      return [];
    }
  }

  // Assign gate to event
  Future<GateAssignment?> assignGateToEvent({
    required String gateId,
    required String eventId,
    String? scannerId,
  }) async {
    try {
      final response = await _apiClient.client.post(
        '/gates/assign',
        data: {
          'gate_id': gateId,
          'event_id': eventId,
          if (scannerId != null) 'scanner_id': scannerId,
        },
      );
      return GateAssignment.fromJson(response.data);
    } catch (e) {
      debugPrint('Error assigning gate to event: $e');
      return null;
    }
  }

  // Remove gate from event
  Future<bool> removeGateFromEvent(String assignmentId) async {
    try {
      await _apiClient.client.delete('/gates/assignment/$assignmentId');
      return true;
    } catch (e) {
      debugPrint('Error removing gate from event: $e');
      return false;
    }
  }

  // Assign scanner to gate
  Future<bool> assignScannerToGate(String assignmentId, String scannerId) async {
    try {
      await _apiClient.client.put(
        '/gates/assignment/$assignmentId/scanner',
        data: {'scanner_id': scannerId},
      );
      return true;
    } catch (e) {
      debugPrint('Error assigning scanner to gate: $e');
      return false;
    }
  }

  // Remove scanner from gate
  Future<bool> removeScannerFromGate(String assignmentId) async {
    try {
      await _apiClient.client.delete('/gates/assignment/$assignmentId/scanner');
      return true;
    } catch (e) {
      debugPrint('Error removing scanner from gate: $e');
      return false;
    }
  }

  // Get available scanners
  Future<List<User>> fetchScanners() async {
    try {
      final response = await _apiClient.client.get('/gates/scanners');
      return (response.data as List).map((u) => User.fromJson(u)).toList();
    } catch (e) {
      debugPrint('Error fetching scanners: $e');
      return [];
    }
  }
}
