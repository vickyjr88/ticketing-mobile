import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/admin_service.dart';
import '../services/user_service.dart';
import '../models/order.dart';

class OrderDetailsScreen extends StatefulWidget {
  final String orderId;

  const OrderDetailsScreen({super.key, required this.orderId});

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  Order? _order;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  Future<void> _loadOrder() async {
    setState(() => _isLoading = true);
    final order = await context.read<UserService>().fetchOrderDetails(widget.orderId);
    setState(() {
      _order = order;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _order == null
              ? const Center(child: Text('Order not found'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Order Information',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              const SizedBox(height: 16),
                              _buildInfoRow('Order ID', _order!.id),
                              const SizedBox(height: 8),
                              _buildInfoRow('Event', _order!.eventTitle),
                              const SizedBox(height: 8),
                              _buildInfoRow('Status', _order!.statusDisplay),
                              const SizedBox(height: 8),
                              _buildInfoRow('Payment Status', _order!.paymentStatusDisplay),
                              if (_order!.paymentProvider != null) ...[
                                const SizedBox(height: 8),
                                _buildInfoRow('Payment Provider', _order!.paymentProvider!),
                              ],
                              const SizedBox(height: 8),
                              _buildInfoRow(
                                'Order Date',
                                DateFormat('MMM dd, yyyy HH:mm').format(_order!.createdAt),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Customer Information',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              const SizedBox(height: 16),
                              if (_order!.userName != null)
                                _buildInfoRow('Name', _order!.userName!),
                              if (_order!.userEmail != null) ...[
                                const SizedBox(height: 8),
                                _buildInfoRow('Email', _order!.userEmail!),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (_order!.items != null && _order!.items!.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        if (_order!.paymentPlan != null) ...[
                           Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Lipa Pole Pole Plan',
                                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                  const SizedBox(height: 16),
                                  _buildInfoRow('Status', _order!.paymentPlan!['status'] ?? 'Unknown'),
                                  const SizedBox(height: 8),
                                  _buildInfoRow('Balance', _formatCurrency(double.tryParse(_order!.paymentPlan!['remaining_amount']?.toString() ?? '0') ?? 0.0)),
                                  const SizedBox(height: 8),
                                  _buildInfoRow('Next Due', 
                                     _order!.paymentPlan!['next_payment_date'] != null 
                                       ? DateFormat('MMM dd, yyyy').format(DateTime.parse(_order!.paymentPlan!['next_payment_date'])) 
                                       : 'N/A'
                                  ),
                                  if (_order!.paymentPlan!['status'] != 'PAID') ...[
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      width: double.infinity,
                                      child: FilledButton.icon(
                                        onPressed: _payNextInstallment,
                                        icon: const Icon(Icons.payment),
                                        label: const Text('Pay Next Installment'),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Order Items',
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                                const SizedBox(height: 16),
                                ..._order!.items!.map((item) => _buildOrderItem(item)),
                                const Divider(height: 32),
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
                                      _formatCurrency(_order!.totalAmount),
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _buildOrderItem(OrderItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.tierName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${_formatCurrency(item.unitPrice)} × ${item.quantity}',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            _formatCurrency(item.subtotal),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  void _payNextInstallment() {
    if (_order == null || _order!.paymentPlan == null) return;
    
    final balance = double.tryParse(_order!.paymentPlan!['remaining_amount']?.toString() ?? '0') ?? 0.0;
    final controller = TextEditingController(text: balance.toStringAsFixed(0));
    String provider = 'MPESA';
    final phoneController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Pay Installment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                decoration: const InputDecoration(labelText: 'Amount (KES)'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: provider,
                items: const [
                  DropdownMenuItem(value: 'MPESA', child: Text('M-Pesa')),
                  DropdownMenuItem(value: 'PAYSTACK', child: Text('Paystack (Card)')),
                ],
                onChanged: (val) => setDialogState(() => provider = val!),
                decoration: const InputDecoration(labelText: 'Payment Method'),
              ),
              if (provider == 'MPESA') ...[
                const SizedBox(height: 16),
                TextField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'Phone Number (e.g., 254...)'),
                  keyboardType: TextInputType.phone,
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final amount = double.tryParse(controller.text);
                if (amount == null || amount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid amount')));
                  return;
                }
                
                Navigator.pop(ctx);
                
                try {
                  setState(() => _isLoading = true);
                  final result = await context.read<UserService>().topUpLayawayOrder(
                    orderId: _order!.id,
                    amount: amount,
                    paymentProvider: provider,
                    phoneNumber: provider == 'MPESA' ? phoneController.text : null,
                    successUrl: 'https://tickets.vitaldigitalmedia.net/layaway?success=true',
                  );
                  
                  if (provider == 'MPESA') {
                     ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment initiated. Check your phone.')));
                  } else if (result['paymentData']?['data']?['authorization_url'] != null) {
                      final url = Uri.parse(result['paymentData']['data']['authorization_url']);
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url, mode: LaunchMode.externalApplication);
                      }
                  }
                   
                  _loadOrder();
                } catch (e) {
                  setState(() => _isLoading = false);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Payment failed: $e')));
                }
              },
              child: const Text('Pay'),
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
