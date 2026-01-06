import 'package:flutter/foundation.dart';
import '../api/api_client.dart';
import '../models/ticket.dart';

class ScannerService extends ChangeNotifier {
  final ApiClient _apiClient;
  bool _isScanning = false;
  CheckInResponse? _lastScanResult;

  ScannerService(this._apiClient);

  bool get isScanning => _isScanning;
  CheckInResponse? get lastScanResult => _lastScanResult;

  Future<CheckInResponse> checkInTicket(String qrHash) async {
    try {
      _isScanning = true;
      notifyListeners();

      final response = await _apiClient.client.post(
        '/tickets/check-in',
        data: {'qrHash': qrHash},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _lastScanResult = CheckInResponse(
          success: true,
          message: response.data['message'] ?? 'Ticket checked in successfully',
          ticket: Ticket.fromJson(response.data['ticket']),
        );
      } else {
        _lastScanResult = CheckInResponse(
          success: false,
          message: response.data['message'] ?? 'Check-in failed',
        );
      }
    } catch (e) {
      debugPrint('Check-in error: $e');
      _lastScanResult = CheckInResponse(
        success: false,
        message: e.toString().contains('already checked in')
            ? 'This ticket has already been checked in'
            : 'Failed to check in ticket: ${e.toString()}',
      );
    } finally {
      _isScanning = false;
      notifyListeners();
    }

    return _lastScanResult!;
  }

  Future<Map<String, dynamic>> getScannerStats() async {
    try {
      final response = await _apiClient.client.get('/tickets/scanner/stats');
      return response.data;
    } catch (e) {
      debugPrint('Error fetching scanner stats: $e');
      return {};
    }
  }

  /// Fetch gate ingress stats for a specific event
  Future<List<Map<String, dynamic>>> getGateStats(String eventId) async {
    try {
      final response = await _apiClient.client.get('/tickets/scanner/stats/$eventId');
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching gate stats: $e');
      return [];
    }
  }

  void clearLastResult() {
    _lastScanResult = null;
    notifyListeners();
  }
}
