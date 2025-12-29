import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:dio/dio.dart';
import '../services/user_service.dart';
import '../services/auth_service.dart';
import '../models/event.dart';

class CheckoutScreen extends StatefulWidget {
  final String eventId;

  const CheckoutScreen({super.key, required this.eventId});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  Event? _event;
  Map<String, List<TicketTier>> _tiers = {};
  Map<String, int> _selectedQuantities = {};
  String _paymentProvider = 'PAYSTACK';
  bool _isLoading = true;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _loadEventData();
  }

  Future<void> _loadEventData() async {
    setState(() => _isLoading = true);

    final userService = context.read<UserService>();
    final event = await userService.fetchEventDetails(widget.eventId);
    final tiers = await userService.fetchEventTiers(widget.eventId);

    setState(() {
      _event = event;
      _tiers = tiers;
      _isLoading = false;
    });
  }

  double get _totalAmount {
    double total = 0;
    _selectedQuantities.forEach((tierId, quantity) {
      final tier = _findTierById(tierId);
      if (tier != null) {
        total += tier.price * quantity;
      }
    });
    return total;
  }

  TicketTier? _findTierById(String tierId) {
    for (var tierList in _tiers.values) {
      for (var tier in tierList) {
        if (tier.id == tierId) return tier;
      }
    }
    return null;
  }

  void _updateQuantity(String tierId, int quantity) {
    setState(() {
      if (quantity > 0) {
        _selectedQuantities[tierId] = quantity;
      } else {
        _selectedQuantities.remove(tierId);
      }
    });
  }

  Future<void> _handleCheckout() async {
    if (_selectedQuantities.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one ticket'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final items = _selectedQuantities.entries.map((entry) {
        return {
          'tierId': entry.key,
          'quantity': entry.value,
        };
      }).toList();

      final result = await context.read<UserService>().checkout(
            eventId: widget.eventId,
            items: items,
            paymentProvider: _paymentProvider,
          );

      if (!mounted) return;

      if (result != null && result['payment_url'] != null) {
        // Open payment URL
        final url = Uri.parse(result['payment_url']);
        if (await canLaunchUrl(url)) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
          
          if (mounted) {
            // Navigate to orders after launching payment
            Navigator.of(context).pushReplacementNamed('/my-orders');
            
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Complete payment in the browser. Check My Orders for status.'),
                duration: Duration(seconds: 5),
              ),
            );
          }
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Order created! Check My Orders for details.'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pushReplacementNamed('/my-orders');
      }
    } catch (e) {
      if (!mounted) return;
      
      String message = 'Checkout failed: ${e.toString()}';
      if (e is DioException) {
        if (e.response?.statusCode == 500) {
           message = 'System error (500). Please log out and log in again to refresh your session.';
        } else if (e.response?.data is Map && (e.response!.data as Map).containsKey('message')) {
           message = e.response!.data['message'];
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
             label: 'Login',
             textColor: Colors.white,
             onPressed: () {
                context.read<AuthService>().logout();
                Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
             },
          ),
        ),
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
        appBar: AppBar(title: const Text('Checkout')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_event == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: const Center(child: Text('Event not found')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
      ),
      body: Column(
        children: [
          // Event Info Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _event!.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('MMM dd, yyyy').format(_event!.startDate),
                  style: TextStyle(color: Colors.grey[700]),
                ),
              ],
            ),
          ),

          // Ticket Selection
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Select Tickets',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 16),

                ..._tiers.entries.map((entry) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...entry.value.map((tier) => _buildTierSelector(tier)),
                      const SizedBox(height: 16),
                    ],
                  );
                }).toList(),

                const Divider(height: 32),

                // Payment Method
                Text(
                  'Payment Method',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                RadioListTile<String>(
                  title: const Text('Paystack'),
                  subtitle: const Text('Pay with M-Pesa, Card, or Bank'),
                  value: 'PAYSTACK',
                  groupValue: _paymentProvider,
                  onChanged: (value) {
                    setState(() => _paymentProvider = value!);
                  },
                ),
                RadioListTile<String>(
                  title: const Text('Stripe'),
                  subtitle: const Text('Pay with Credit/Debit Card'),
                  value: 'STRIPE',
                  groupValue: _paymentProvider,
                  onChanged: (value) {
                    setState(() => _paymentProvider = value!);
                  },
                ),
              ],
            ),
          ),

          // Total and Checkout Button
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _formatCurrency(_totalAmount),
                        style: TextStyle(
                          fontSize: 24,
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
                      onPressed: _isProcessing ? null : _handleCheckout,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isProcessing
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text(
                              'Proceed to Payment',
                              style: TextStyle(fontSize: 16),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTierSelector(TicketTier tier) {
    final isAvailable = tier.remainingQuantity > 0;
    final currentQuantity = _selectedQuantities[tier.id] ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tier.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatCurrency(tier.price),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${tier.remainingQuantity} available',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isAvailable)
                  Row(
                    children: [
                      IconButton(
                        onPressed: currentQuantity > 0
                            ? () => _updateQuantity(tier.id, currentQuantity - 1)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Container(
                        width: 40,
                        alignment: Alignment.center,
                        child: Text(
                          currentQuantity.toString(),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: currentQuantity < tier.maxQtyPerOrder &&
                                currentQuantity < tier.remainingQuantity
                            ? () => _updateQuantity(tier.id, currentQuantity + 1)
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Sold Out',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat.currency(symbol: 'KES ', decimalDigits: 0);
    return formatter.format(amount);
  }
}
