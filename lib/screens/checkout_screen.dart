import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:dio/dio.dart';
import '../services/user_service.dart';
import '../services/auth_service.dart';
import '../models/event.dart';
import '../models/product.dart';

class CheckoutScreen extends StatefulWidget {
  final String eventId;
  final Map<String, int>? initialProducts;

  const CheckoutScreen({super.key, required this.eventId, this.initialProducts});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  Event? _event;
  Map<String, List<TicketTier>> _tiers = {};
  Map<String, int> _selectedQuantities = {};
  List<Product> _products = []; // Add-ons
  Map<String, int> _selectedProductQuantities = {};
  String _paymentProvider = 'PAYSTACK';
  bool _isLoading = true;
  bool _isProcessing = false;

  // Promo code state
  final TextEditingController _promoController = TextEditingController();
  bool _promoLoading = false;
  String? _promoError;
  Map<String, dynamic>? _appliedPromo; // {code, discount_amount, discount_type, discount_value}

  // Layaway state
  bool _isLayaway = false;
  double _initialPaymentAmount = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialProducts != null) {
      _selectedProductQuantities.addAll(widget.initialProducts!);
    }
    _loadEventData();
  }

  Future<void> _loadEventData() async {
    setState(() => _isLoading = true);

    final userService = context.read<UserService>();
    final event = await userService.fetchEventDetails(widget.eventId);
    final tiers = await userService.fetchEventTiers(widget.eventId);
    final products = await userService.fetchEventProducts(widget.eventId);

    setState(() {
      _event = event;
      _tiers = tiers;
      _products = products;
      _isLoading = false;
    });
  }

  double get _subtotal {
    double total = 0;
    _selectedQuantities.forEach((tierId, quantity) {
      final tier = _findTierById(tierId);
      if (tier != null) {
        total += tier.price * quantity;
      }
    });
    
    _selectedProductQuantities.forEach((productId, quantity) {
        try {
            final product = _products.firstWhere((p) => p.id == productId);
            total += product.price * quantity;
        } catch (_) {}
    });

    return total;
  }

  double get _totalAmount {
    double subtotal = _subtotal;
    if (_appliedPromo != null && _appliedPromo!['discount_amount'] != null) {
      final discount = (_appliedPromo!['discount_amount'] as num).toDouble();
      return subtotal - discount > 0 ? subtotal - discount : 0;
    }
    return subtotal;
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
      // Clear promo when quantities change
      if (_appliedPromo != null) {
        _appliedPromo = null;
        _promoError = 'Promo cleared - please re-apply';
      }
    });
  }

  void _updateProductQuantity(String productId, int quantity) {
    setState(() {
      if (quantity > 0) {
        _selectedProductQuantities[productId] = quantity;
      } else {
        _selectedProductQuantities.remove(productId);
      }
      // Clear promo when quantities change
      if (_appliedPromo != null) {
        _appliedPromo = null;
        _promoError = 'Promo cleared - please re-apply';
      }
    });
  }

  Future<void> _validatePromoCode() async {
    final code = _promoController.text.trim();
    if (code.isEmpty) {
      setState(() => _promoError = 'Please enter a promo code');
      return;
    }

    setState(() {
      _promoLoading = true;
      _promoError = null;
    });

    try {
      final result = await context.read<UserService>().validatePromoCode(
        code: code,
        eventId: widget.eventId,
        subtotal: _subtotal,
        productIds: _selectedProductQuantities.keys.toList(),
      );

      setState(() {
        _promoLoading = false;
        if (result['valid'] == true) {
          _appliedPromo = {
            'code': result['code'],
            'discount_amount': result['discount_amount'],
            'discount_type': result['discount_type'],
            'discount_value': result['discount_value'],
          };
          _promoError = null;
        } else {
          _promoError = result['error'] ?? 'Invalid promo code';
          _appliedPromo = null;
        }
      });
    } catch (e) {
      setState(() {
        _promoLoading = false;
        _promoError = 'Failed to validate promo code';
      });
    }
  }

  void _removePromo() {
    setState(() {
      _appliedPromo = null;
      _promoError = null;
      _promoController.clear();
    });
  }

  Future<void> _handleCheckout() async {
    if (_selectedQuantities.isEmpty && _selectedProductQuantities.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one ticket or item'),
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

      final products = _selectedProductQuantities.entries.map((entry) {
        return {
          'productId': entry.key,
          'quantity': entry.value,
        };
      }).toList();

      final result = await context.read<UserService>().checkout(
            eventId: widget.eventId,
            items: items,
            products: products.isNotEmpty ? products : null,
            paymentProvider: _paymentProvider,
            promoCode: _appliedPromo?['code'] as String?,
            layaway: _isLayaway,
            initialPayment: _isLayaway ? _initialPaymentAmount : null,
          );

      if (!mounted) return;

      if (result != null && result['order'] != null) {
        final orderId = result['order']['id']; // Verify structure from backend response
        
        // Step 2: Initiate Payment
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
                const SnackBar(
                  content: Text('Payment initiated. Please complete in browser.'),
                  duration: Duration(seconds: 5),
                ),
              );
            }
            return;
          }
        }
      } 
      
      // Fallback if no payment URL or direct success
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order created! Check My Orders to pay.'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pushReplacementNamed('/my-orders');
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

                if (_products.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text(
                    'Add-Ons',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),
                  ..._products.map((p) => _buildProductSelector(p)),
                ],

                const Divider(height: 32),

                if (_totalAmount >= 1000) ...[
                  SwitchListTile(
                    title: const Text('Lipa Pole Pole (Layaway)'),
                    subtitle: const Text('Pay 20% now and the rest later'),
                    value: _isLayaway,
                    activeColor: Theme.of(context).primaryColor,
                    onChanged: (val) {
                      setState(() {
                        _isLayaway = val;
                        if (val) {
                          _initialPaymentAmount = _totalAmount * 0.2;
                        }
                      });
                    },
                  ),
                  if (_isLayaway)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Initial Deposit',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(_formatCurrency(_initialPaymentAmount)),
                                Text('${((_initialPaymentAmount / _totalAmount) * 100).toStringAsFixed(0)}%'),
                              ],
                            ),
                            Slider(
                              value: _initialPaymentAmount.clamp(_totalAmount * 0.2, _totalAmount),
                              min: _totalAmount * 0.2,
                              max: _totalAmount,
                              onChanged: (val) {
                                setState(() => _initialPaymentAmount = val);
                              },
                            ),
                            const Divider(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Remaining Balance:'),
                                Text(
                                  _formatCurrency(_totalAmount - _initialPaymentAmount),
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  const Divider(height: 32),
                ],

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

          // Promo Code Section
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.local_offer, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Promo Code',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_appliedPromo != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _appliedPromo!['code'] ?? '',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green.shade800,
                                  ),
                                ),
                                Text(
                                  _appliedPromo!['discount_type'] == 'PERCENTAGE'
                                      ? '${_appliedPromo!['discount_value']}% off'
                                      : 'KES ${_appliedPromo!['discount_value']} off',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.green.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.red),
                            onPressed: _removePromo,
                          ),
                        ],
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _promoController,
                            decoration: InputDecoration(
                              hintText: 'Enter code',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              errorText: _promoError,
                            ),
                            textCapitalization: TextCapitalization.characters,
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: _promoLoading ? null : _validatePromoCode,
                          child: _promoLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Apply'),
                        ),
                      ],
                    ),
                ],
              ),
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
                  // Subtotal
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Subtotal',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      Text(
                        _formatCurrency(_subtotal),
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                  // Discount row (if promo applied)
                  if (_appliedPromo != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Discount (${_appliedPromo!['code']})',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.green[600],
                          ),
                        ),
                        Text(
                          '-${_formatCurrency((_appliedPromo!['discount_amount'] as num).toDouble())}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.green[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                  const Divider(height: 16),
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

  Widget _buildProductSelector(Product product) {
    final isAvailable = product.stock > 0;
    final currentQuantity = _selectedProductQuantities[product.id] ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (product.imageUrl != null)
                   Container(
                     width: 60, height: 60,
                     margin: const EdgeInsets.only(right: 12),
                     decoration: BoxDecoration(
                       borderRadius: BorderRadius.circular(8),
                       image: DecorationImage(image: NetworkImage(product.imageUrl!), fit: BoxFit.cover),
                     ),
                   ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      if (product.description.isNotEmpty)
                          Text(product.description, style: TextStyle(fontSize: 12, color: Colors.grey[600]), maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Text(
                        _formatCurrency(product.price),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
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
                            ? () => _updateProductQuantity(product.id, currentQuantity - 1)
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
                        onPressed: currentQuantity < product.stock
                            ? () => _updateProductQuantity(product.id, currentQuantity + 1)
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
