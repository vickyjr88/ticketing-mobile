import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/admin_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminService>().fetchStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    final adminService = context.watch<AdminService>();
    final stats = adminService.stats;

    // Calculate derived stats
    final activeEvents = stats?['activeEvents'] ?? 0;
    final draftEvents = stats?['draftEvents'] ?? 0;
    final totalEvents = activeEvents + draftEvents;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
      ),
      body: adminService.isLoading
          ? const Center(child: CircularProgressIndicator())
          : stats == null
              ? const Center(child: Text('Failed to load stats'))
              : RefreshIndicator(
                  onRefresh: () => context.read<AdminService>().fetchStats(),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Overview Cards
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 1.2, // Increased height to prevent overflow
                        children: [
                          _buildStatCard(
                            context,
                            title: 'Total Revenue',
                            value: _formatCurrency(stats['totalRevenue'] ?? 0),
                            icon: Icons.attach_money,
                            color: Colors.orange,
                          ),
                          _buildStatCard(
                            context,
                            title: 'Tickets Sold',
                            value: stats['totalTicketsSold']?.toString() ?? '0',
                            icon: Icons.confirmation_number,
                            color: Colors.green,
                          ),
                          _buildStatCard(
                            context,
                            title: 'Total Users',
                            value: stats['totalUsers']?.toString() ?? '0',
                            icon: Icons.people,
                            color: Colors.purple,
                          ),
                          _buildStatCard(
                            context,
                            title: 'Active Events',
                            value: activeEvents.toString(),
                            icon: Icons.event_available,
                            color: Colors.blue,
                          ),
                          _buildStatCard(
                            context,
                            title: 'Check-ins',
                            value: stats['ticketsCheckedIn']?.toString() ?? '0',
                            icon: Icons.qr_code_scanner,
                            color: Colors.teal,
                          ),
                          _buildStatCard(
                            context,
                            title: 'Conversion',
                            value: stats['conversionRate']?.toString() ?? '0%',
                            icon: Icons.trending_up,
                            color: Colors.indigo,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Recent Activity (if available in stats/backend)
                      if (stats['recentOrders'] != null) ...[
                        Text(
                          'Recent Orders',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 12),
                        ...List.generate(
                          (stats['recentOrders'] as List).length,
                          (index) {
                            final order = stats['recentOrders'][index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      Theme.of(context).colorScheme.primaryContainer,
                                  child: Icon(
                                    Icons.receipt,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                                title: Text(
                                  order['event']?['title'] ?? 'Unknown Event',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  '${order['user']?['first_name'] ?? ''} ${order['user']?['last_name'] ?? ''}'
                                      .trim(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: Text(
                                  _formatCurrency(order['total_amount'] ?? 0),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12), // Reduced padding
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min, // Use min size
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(6), // Reduced padding
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 16),
                ),
              ],
            ),
            const Spacer(),
            FittedBox( // Prevent text overflow
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatCurrency(dynamic amount) {
    if (amount == null) return 'KES 0';
    try {
      final formatter = NumberFormat.currency(symbol: 'KES ', decimalDigits: 0);
      return formatter.format(amount); // amount can be string or number
    } catch (e) {
      return 'KES $amount';
    }
  }
}
