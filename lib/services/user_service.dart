import 'package:flutter/foundation.dart';
import '../api/api_client.dart';
import '../models/event.dart';
import '../models/order.dart';
import '../models/ticket.dart';

class UserService extends ChangeNotifier {
  final ApiClient _apiClient;
  
  List<Event> _publicEvents = [];
  List<Order> _myOrders = [];
  List<Ticket> _myTickets = [];
  Map<String, dynamic>? _lotteryEligibility;
  bool _isLoading = false;

  UserService(this._apiClient);

  List<Event> get publicEvents => _publicEvents;
  List<Order> get myOrders => _myOrders;
  List<Ticket> get myTickets => _myTickets;
  Map<String, dynamic>? get lotteryEligibility => _lotteryEligibility;
  bool get isLoading => _isLoading;

  // Public Events
  Future<void> fetchPublicEvents() async {
    try {
      _isLoading = true;
      notifyListeners();

      final response = await _apiClient.client.get('/events');
      _publicEvents = (response.data as List)
          .map((e) => Event.fromJson(e))
          .toList();
    } catch (e) {
      debugPrint('Error fetching public events: $e');
      _publicEvents = [];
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

  Future<Map<String, List<TicketTier>>> fetchEventTiers(String eventId) async {
    try {
      final response = await _apiClient.client.get('/events/$eventId/tiers');
      final data = response.data as Map<String, dynamic>;
      
      final Map<String, List<TicketTier>> grouped = {};
      data.forEach((category, tiers) {
        grouped[category] = (tiers as List)
            .map((t) => TicketTier.fromJson(t))
            .toList();
      });
      
      return grouped;
    } catch (e) {
      debugPrint('Error fetching event tiers: $e');
      return {};
    }
  }

  // Orders & Checkout
  Future<Map<String, dynamic>?> checkout({
    required String eventId,
    required List<Map<String, dynamic>> items,
    required String paymentProvider,
  }) async {
    try {
      final response = await _apiClient.client.post(
        '/orders/checkout',
        data: {
          'eventId': eventId,
          'items': items,
          'paymentProvider': paymentProvider,
        },
      );
      return response.data;
    } catch (e) {
      debugPrint('Error during checkout: $e');
      rethrow;
    }
  }

  Future<void> fetchMyOrders() async {
    try {
      _isLoading = true;
      notifyListeners();

      final response = await _apiClient.client.get('/orders/my-orders');
      _myOrders = (response.data as List)
          .map((o) => Order.fromJson(o))
          .toList();
    } catch (e) {
      debugPrint('Error fetching my orders: $e');
      _myOrders = [];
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

  // Tickets
  Future<void> fetchMyTickets() async {
    try {
      _isLoading = true;
      notifyListeners();

      final response = await _apiClient.client.get('/tickets/my-tickets');
      _myTickets = (response.data as List)
          .map((t) => Ticket.fromJson(t))
          .toList();
    } catch (e) {
      debugPrint('Error fetching my tickets: $e');
      _myTickets = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> getTicketQRCode(String ticketId) async {
    try {
      final response = await _apiClient.client.get('/tickets/$ticketId/qr-code');
      return response.data['qr_code'];
    } catch (e) {
      debugPrint('Error fetching QR code: $e');
      return null;
    }
  }

  // Lottery
  Future<void> checkLotteryEligibility(String eventId) async {
    try {
      final response = await _apiClient.client.get('/lottery/eligible/$eventId');
      _lotteryEligibility = response.data;
      notifyListeners();
    } catch (e) {
      debugPrint('Error checking lottery eligibility: $e');
      _lotteryEligibility = null;
      notifyListeners();
    }
  }

  Future<bool> enterLottery(String eventId) async {
    try {
      await _apiClient.client.post('/lottery/enter/$eventId');
      return true;
    } catch (e) {
      debugPrint('Error entering lottery: $e');
      return false;
    }
  }

  Future<bool> optOutOfLottery(String eventId) async {
    try {
      await _apiClient.client.delete('/lottery/opt-out/$eventId');
      return true;
    } catch (e) {
      debugPrint('Error opting out of lottery: $e');
      return false;
    }
  }

  Future<List<dynamic>> getMyLotteryEntries() async {
    try {
      final response = await _apiClient.client.get('/lottery/my-entries');
      return response.data as List;
    } catch (e) {
      debugPrint('Error fetching lottery entries: $e');
      return [];
    }
  }

  Future<List<dynamic>> getLotteryWinners(String eventId) async {
    try {
      final response = await _apiClient.client.get('/lottery/event/$eventId/winners');
      return response.data as List;
    } catch (e) {
      debugPrint('Error fetching lottery winners: $e');
      return [];
    }
  }
}
