import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:dio/dio.dart';
import '../services/user_service.dart';
import '../services/auth_service.dart';
import '../models/event.dart';

class AdoptScreen extends StatefulWidget {
  final String eventId;
  final String tierId;

  const AdoptScreen({
    super.key,
    required this.eventId,
    required this.tierId,
  });

  @override
  State<AdoptScreen> createState() => _AdoptScreenState();
}

class _AdoptScreenState extends State<AdoptScreen> {
  Event? _event;
  TicketTier? _tier;
  int _quantity = 1;
  String _paymentProvider = 'PAYSTACK';
  bool _isLoading = true;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final userService = context.read<UserService>();
    try {
      final event = await userService.fetchEventDetails(widget.eventId);
      final tiersMap = await userService.fetchEventTiers(widget.eventId);
      
      TicketTier? foundTier;
      for (var list in tiersMap.values) {
        for (var t in list) {
          if (t.id == widget.tierId) {
            foundTier = t;
            break;
          }
        }
      }

      if (mounted) {
        setState(() {
          _event = event;
          _tier = foundTier;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
      }
    }
  }

  double get _totalAmount {
    return (_tier?.price ?? 0) * _quantity;
  }

  Future<void> _handleAdopt() async {
    setState(() => _isProcessing = true);

    try {
      final result = await context.read<UserService>().adoptTickets(
            eventId: widget.eventId,
            tierId: widget.tierId,
            quantity: _quantity,
            paymentProvider: _paymentProvider,
          );

      if (!mounted) return;

      if (result != null && result['order'] != null) {
        final orderId = result['order']['id'];
        
        final paymentResult = await context.read<UserService>().initiatePayment(
          orderId: orderId,
          successUrl: 'https://pipita.com/success',
          cancelUrl: 'https://pipita.com/cancel',
        );

        if (!mounted) return;

        if (paymentResult != null && (paymentResult['authorization_url'] != null || paymentResult['paymentUrl'] != null)) {
          final urlStr = paymentResult['authorization_url'] ?? paymentResult['paymentUrl'];
          final url = Uri.parse(urlStr);
          if (await canLaunchUrl(url)) {
            await launchUrl(url, mode: LaunchMode.externalApplication);
            
            if (mounted) {
              Navigator.of(context).pushReplacementNamed('/my-orders');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Donation initiated. Please complete in browser.')),
              );
            }
            return;
          }
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Donation recorded! Check My Orders.'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pushReplacementNamed('/my-orders');
    } catch (e) {
      if (!mounted) return;
      
      String message = 'Adoption failed: ${e.toString()}';
      if (e is DioException) {
        if (e.response?.data is Map && (e.response!.data as Map).containsKey('message')) {
           message = e.response!.data['message'];
        }
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Adopt Ticket')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_event == null || _tier == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Adopt Ticket')),
        body: const Center(child: Text('Data not found')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Adopt Ticket')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const Icon(Icons.volunteer_activism, size: 32, color: Colors.orange),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Adopt a Ticket',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const Text(
                        'Purchase a ticket for the community pool',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Tier Info
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      _tier!.name,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'KES ${_tier!.price.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 24,
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Quantity
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Quantity', style: TextStyle(fontSize: 18)),
                Row(
                  children: [
                    IconButton(
                      onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '$_quantity',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      onPressed: _quantity < 10 ? () => setState(() => _quantity++) : null,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 32),

            // Payment Method
            Text(
              'Payment Method',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            RadioListTile<String>(
              title: const Text('Paystack'),
              value: 'PAYSTACK',
              groupValue: _paymentProvider,
              onChanged: (v) => setState(() => _paymentProvider = v!),
            ),
            RadioListTile<String>(
              title: const Text('M-Pesa'),
              value: 'MPESA',
              groupValue: _paymentProvider,
              onChanged: (v) => setState(() => _paymentProvider = v!),
            ),
            const SizedBox(height: 24),

            // Total & Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Donation',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  'KES ${_totalAmount.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isProcessing ? null : _handleAdopt,
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                child: _isProcessing
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Confirm Donation'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
