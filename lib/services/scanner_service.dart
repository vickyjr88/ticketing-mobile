import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../api/api_client.dart';
import '../models/ticket.dart';

class ScannerService extends ChangeNotifier {
  final ApiClient _apiClient;
  bool _isScanning = false;
  CheckInResponse? _lastScanResult;

  ScannerService(this._apiClient);

  bool get isScanning => _isScanning;
  CheckInResponse? get lastScanResult => _lastScanResult;

  Future<CheckInResponse> checkInTicket(String qrData) async {
    try {
      _isScanning = true;
      notifyListeners();

      debugPrint('Raw QR data: $qrData');
      
      // Parse the QR code data - it's a JSON object containing ticketId, eventId, qrHash
      String qrHash;
      try {
        final parsed = jsonDecode(qrData);
        if (parsed is Map && parsed['qrHash'] != null) {
          qrHash = parsed['qrHash'];
          debugPrint('Extracted qrHash: $qrHash');
        } else {
          // Fallback: maybe it's just the raw hash
          qrHash = qrData;
          debugPrint('Using raw QR data as qrHash');
        }
      } catch (e) {
        // Not JSON, use the raw value
        qrHash = qrData;
        debugPrint('QR data is not JSON, using raw value');
      }
      
      final response = await _apiClient.client.post(
        '/tickets/check-in',
        data: {'qrHash': qrHash},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _lastScanResult = CheckInResponse(
          success: true,
          message: response.data['message'] ?? 'Ticket checked in successfully',
          ticket: response.data['ticket'] != null 
            ? Ticket.fromJson(response.data['ticket']) 
            : null,
        );
      } else {
        _lastScanResult = CheckInResponse(
          success: false,
          message: response.data['message'] ?? 'Check-in failed',
        );
      }
    } on DioException catch (e) {
      debugPrint('Check-in DioException: ${e.type} - ${e.response?.statusCode}');
      String errorMessage;
      
      if (e.response?.statusCode == 404) {
        // Check if this is a "ticket not found" or "endpoint not found"
        final responseData = e.response?.data;
        if (responseData is Map && responseData['message'] != null) {
          errorMessage = responseData['message'];
        } else {
          errorMessage = 'Ticket not found. Please check the QR code is valid.';
        }
      } else if (e.response?.statusCode == 401) {
        errorMessage = 'Authentication required. Please log in again.';
      } else if (e.response?.statusCode == 400) {
        final responseData = e.response?.data;
        errorMessage = responseData?['message'] ?? 'Invalid QR code format';
      } else if (e.response?.statusCode == 409) {
        errorMessage = 'This ticket has already been checked in';
      } else if (e.type == DioExceptionType.connectionTimeout) {
        errorMessage = 'Connection timeout. Please check your internet.';
      } else if (e.type == DioExceptionType.connectionError) {
        errorMessage = 'Cannot connect to server. Please check your network.';
      } else {
        final responseData = e.response?.data;
        if (responseData is Map && responseData['message'] != null) {
          errorMessage = responseData['message'];
        } else {
          errorMessage = 'Check-in failed. Please try again.';
        }
      }
      
      _lastScanResult = CheckInResponse(
        success: false,
        message: errorMessage,
      );
    } catch (e) {
      debugPrint('Check-in error: $e');
      _lastScanResult = CheckInResponse(
        success: false,
        message: 'An unexpected error occurred. Please try again.',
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
