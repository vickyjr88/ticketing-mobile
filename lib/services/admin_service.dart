import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../api/api_client.dart';
import '../models/event.dart';
import '../models/order.dart';
import '../models/user.dart';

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
  Future<void> fetchAllEvents({String? status}) async {
    try {
      _isLoading = true;
      notifyListeners();

      final queryParams = status != null ? '?status=$status' : '';
      final response = await _apiClient.client.get('/events/admin/all$queryParams');
      
      _events = (response.data as List)
          .map((e) => Event.fromJson(e))
          .toList();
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
}
