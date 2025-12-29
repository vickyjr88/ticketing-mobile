import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/admin_service.dart';
import '../models/order.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  String? _statusFilter;
  String? _paymentStatusFilter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadOrders();
    });
  }

  Future<void> _loadOrders() async {
    await context.read<AdminService>().fetchOrders(
          status: _statusFilter,
          paymentStatus: _paymentStatusFilter,
        );
  }

  @override
  Widget build(BuildContext context) {
    final adminService = context.watch<AdminService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              setState(() {
                if (value.startsWith('status_')) {
                  _statusFilter = value == 'status_all' ? null : value.substring(7).toUpperCase();
                } else if (value.startsWith('payment_')) {
                  _paymentStatusFilter = value == 'payment_all' ? null : value.substring(8).toUpperCase();
                }
              });
              _loadOrders();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'status_all', child: Text('All Orders')),
              const PopupMenuItem(value: 'status_completed', child: Text('Completed')),
              const PopupMenuItem(value: 'status_pending', child: Text('Pending')),
              const PopupMenuItem(value: 'status_cancelled', child: Text('Cancelled')),
              const PopupMenuDivider(),
              const PopupMenuItem(value: 'payment_all', child: Text('All Payments')),
              const PopupMenuItem(value: 'payment_paid', child: Text('Paid')),
              const PopupMenuItem(value: 'payment_pending', child: Text('Payment Pending')),
              const PopupMenuItem(value: 'payment_failed', child: Text('Payment Failed')),
            ],
          ),
        ],
      ),
      body: adminService.isLoading
          ? const Center(child: CircularProgressIndicator())
          : adminService.orders.isEmpty
              ? const Center(child: Text('No orders found'))
              : RefreshIndicator(
                  onRefresh: _loadOrders,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: adminService.orders.length,
                    itemBuilder: (context, index) {
                      final order = adminService.orders[index];
                      return _buildOrderCard(context, order);
                    },
                  ),
                ),
    );
  }

  Widget _buildOrderCard(BuildContext context, Order order) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, '/orders/${order.id}'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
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
                          order.eventTitle,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (order.userName != null)
                          Text(
                            order.userName!,
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _formatCurrency(order.totalAmount),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _buildStatusChip(order.paymentStatus, isPayment: true),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.calendar_today, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    DateFormat('MMM dd, yyyy HH:mm').format(order.createdAt),
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                  const SizedBox(width: 16),
                  _buildStatusChip(order.status),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status, {bool isPayment = false}) {
    Color color;
    if (isPayment) {
      switch (status) {
        case 'PAID':
          color = Colors.green;
          break;
        case 'PENDING':
          color = Colors.orange;
          break;
        case 'FAILED':
          color = Colors.red;
          break;
        default:
          color = Colors.grey;
      }
    } else {
      switch (status) {
        case 'COMPLETED':
          color = Colors.green;
          break;
        case 'PENDING':
          color = Colors.orange;
          break;
        case 'CANCELLED':
          color = Colors.red;
          break;
        default:
          color = Colors.grey;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat.currency(symbol: 'KES ', decimalDigits: 0);
    return formatter.format(amount);
  }
}
