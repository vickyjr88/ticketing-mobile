import 'package:flutter/foundation.dart';
import '../api/api_client.dart';
import '../models/event.dart';
import '../models/order.dart';
import '../models/ticket.dart';
import '../models/product.dart';
import '../models/paginated_response.dart';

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

  // Featured Event
  Future<Event?> fetchFeaturedEvent() async {
    try {
      final response = await _apiClient.client.get('/events/featured');
      if (response.data != null && response.data['id'] != null) {
        return Event.fromJson(response.data);
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching featured event: $e');
      return null;
    }
  }

  // Public Events
  Future<PaginatedResponse<Event>> fetchPublicEventsPaginated({int page = 1, int limit = 20}) async {
    try {
      final response = await _apiClient.client.get('/events', queryParameters: {
        'page': page,
        'limit': limit,
      });
      
      // Handle both paginated and legacy responses
      if (PaginatedResponse.isPaginatedResponse(response.data)) {
        return PaginatedResponse.fromJson(response.data, (json) => Event.fromJson(json));
      } else {
        // Legacy response - treat as unpaginated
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
      debugPrint('Error fetching public events: $e');
      return PaginatedResponse(
        data: [],
        meta: PaginationMeta.empty(),
      );
    }
  }

  // Legacy method for backward compatibility
  Future<void> fetchPublicEvents() async {
    try {
      _isLoading = true;
      notifyListeners();

      final result = await fetchPublicEventsPaginated();
      _publicEvents = result.data;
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

  // Products
  Future<List<Product>> fetchEventProducts(String eventId) async {
    try {
      final response = await _apiClient.client.get('/products', queryParameters: {'eventId': eventId});
      return (response.data as List).map((p) => Product.fromJson(p)).toList();
    } catch (e) {
      debugPrint('Error fetching products: $e');
      return [];
    }
  }

  Future<PaginatedResponse<Product>> fetchPublicProductsPaginated({String? eventId, int page = 1, int limit = 24}) async {
    try {
      final params = <String, dynamic>{
        'page': page,
        'limit': limit,
      };
      if (eventId != null) params['eventId'] = eventId;
      
      final response = await _apiClient.client.get('/products', queryParameters: params);
      
      if (PaginatedResponse.isPaginatedResponse(response.data)) {
        return PaginatedResponse.fromJson(response.data, (json) => Product.fromJson(json));
      } else {
        final products = (response.data as List).map((p) => Product.fromJson(p)).toList();
        return PaginatedResponse(
          data: products,
          meta: PaginationMeta(
            total: products.length,
            page: 1,
            limit: products.length,
            totalPages: 1,
            hasNextPage: false,
            hasPrevPage: false,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error fetching products: $e');
      return PaginatedResponse(
        data: [],
        meta: PaginationMeta.empty(),
      );
    }
  }

  // Legacy method for backward compatibility
  Future<List<Product>> fetchPublicProducts({String? eventId}) async {
    try {
      final result = await fetchPublicProductsPaginated(eventId: eventId);
      return result.data;
    } catch (e) {
      debugPrint('Error fetching products: $e');
      return [];
    }
  }

  // Orders & Checkout
  Future<Map<String, dynamic>?> checkout({
    required String eventId,
    required List<Map<String, dynamic>> items,
    List<Map<String, dynamic>>? products,
    required String paymentProvider,
    String? promoCode,
    bool layaway = false,
    double? initialPayment,
  }) async {
    try {
      final response = await _apiClient.client.post(
        '/orders/checkout',
        data: {
          'eventId': eventId,
          'items': items,
          if (products != null) 'products': products,
          'paymentProvider': paymentProvider,
          if (promoCode != null) 'promoCode': promoCode,
          if (layaway) 'layaway': true,
          if (initialPayment != null) 'initial_payment': initialPayment,
        },
      );
      return response.data;
    } catch (e) {
      debugPrint('Error during checkout: $e');
      rethrow;
    }
  }

  /// Validate a promo code
  Future<Map<String, dynamic>> validatePromoCode({
    required String code,
    required String eventId,
    required double subtotal,
    List<String>? productIds,
  }) async {
    try {
      final response = await _apiClient.client.post(
        '/promo/validate',
        data: {
          'code': code,
          'eventId': eventId,
          'subtotal': subtotal,
          if (productIds != null) 'productIds': productIds,
        },
      );
      return response.data;
    } catch (e) {
      debugPrint('Error validating promo code: $e');
      return {'valid': false, 'error': 'Failed to validate promo code'};
    }
  }

  Future<Map<String, dynamic>?> adoptTickets({
    required String eventId,
    required String tierId,
    required int quantity,
    required String paymentProvider,
  }) async {
    try {
      final response = await _apiClient.client.post(
        '/orders/adopt',
        data: {
          'eventId': eventId,
          'tierId': tierId,
          'quantity': quantity,
          'paymentProvider': paymentProvider,
        },
      );
      return response.data;
    } catch (e) {
      debugPrint('Error during adoption: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> initiatePayment({
    required String orderId,
    String? phoneNumber,
    String? successUrl,
    String? cancelUrl,
  }) async {
    try {
      final response = await _apiClient.client.post(
        '/payments/initiate/$orderId',
        data: {
          'phoneNumber': phoneNumber,
          'successUrl': successUrl,
          'cancelUrl': cancelUrl,
        },
      );
      return response.data;
    } catch (e) {
      debugPrint('Error initiating payment: $e');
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

  Future<Ticket?> getTicket(String ticketId) async {
    try {
      final response = await _apiClient.client.get('/tickets/$ticketId');
      return Ticket.fromJson(response.data);
    } catch (e) {
      debugPrint('Error fetching ticket: $e');
      return null;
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

  Future<bool> transferTicket(String ticketId, String email) async {
    try {
      await _apiClient.client.post(
        '/tickets/$ticketId/transfer',
        data: {'email': email},
      );
      return true;
    } catch (e) {
      debugPrint('Error transferring ticket: $e');
      rethrow;
    }
  }

  // Waitlist
  Future<void> joinWaitlist(String eventId, String tierId, String email) async {
    try {
      await _apiClient.client.post(
        '/waitlist',
        data: {
          'eventId': eventId,
          'tierId': tierId,
          'email': email,
        },
      );
    } catch (e) {
      debugPrint('Error joining waitlist: $e');
      rethrow;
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

  // Layaway
  Future<Map<String, dynamic>> topUpLayawayOrder({
    required String orderId,
    required double amount,
    required String paymentProvider,
    String? phoneNumber,
    String? successUrl,
    String? cancelUrl,
  }) async {
    try {
      final response = await _apiClient.client.post(
        '/layaway/orders/$orderId/pay',
        data: {
          'amount': amount,
          'paymentProvider': paymentProvider,
          'phoneNumber': phoneNumber,
          'successUrl': successUrl,
          'cancelUrl': cancelUrl,
        },
      );
      return response.data;
    } catch (e) {
      debugPrint('Error topping up layaway order: $e');
      rethrow;
    }
  }
}
