import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/admin_service.dart';
import '../services/scanner_service.dart';
import '../models/event.dart';
import '../widgets/paginated_list_view.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  String? _statusFilter;

  @override
  void initState() {
    super.initState();
    // PaginatedListView handles initial load
  }

  // Not used directly anymore, but kept if needed for refreshes outside of list
  Future<void> _loadEvents() async {
    // This will now just trigger a UI rebuild if needed
    setState(() {});
  }

  Future<void> _showIssueTicket(BuildContext context, Event event) async {
    final tiers = event.ticketTiers ?? [];
    if (tiers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No ticket tiers available for this event')),
      );
      return;
    }

    final emailController = TextEditingController();
    final quantityController = TextEditingController(text: '1');
    String? selectedTierId = tiers.first.id;
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (context) {
        bool isLoading = false;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Issue Complimentary Ticket'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Event: ${event.title}', style: const TextStyle(color: Colors.grey)),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: emailController,
                      decoration: const InputDecoration(labelText: 'Recipient Email'),
                      validator: (v) => v?.contains('@') == true ? null : 'Invalid email',
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: selectedTierId,
                      items: tiers.map((t) => DropdownMenuItem(
                        value: t.id,
                        child: Text('${t.name} (${t.remainingQuantity} left)'),
                      )).toList(),
                      onChanged: (v) => setState(() => selectedTierId = v),
                      decoration: const InputDecoration(labelText: 'Ticket Tier'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: quantityController,
                      decoration: const InputDecoration(labelText: 'Quantity'),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        if (n == null || n < 1 || n > 10) return '1-10';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isLoading ? null : () async {
                    if (formKey.currentState!.validate()) {
                      setState(() => isLoading = true);
                      final success = await context.read<AdminService>().issueComplimentaryTicket(
                        eventId: event.id,
                        tierId: selectedTierId!,
                        email: emailController.text.trim(),
                        quantity: int.parse(quantityController.text),
                      );
                      setState(() => isLoading = false);
                      if (success && context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                           const SnackBar(content: Text('Tickets issued successfully')),
                        );
                      } else if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                           const SnackBar(content: Text('Failed to issue tickets')),
                        );
                      }
                    }
                  },
                  child: isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Issue'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  Future<void> _showGateStats(BuildContext context, Event event) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      final adminService = context.read<AdminService>();
      final stats = await adminService.fetchGateStats(event.id);

      if (!mounted) return;
      Navigator.pop(context);

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.bar_chart, color: Colors.indigo),
              const SizedBox(width: 8),
              Text('Gate Stats: ${event.title}'),
            ],
          ),
          content: stats.isEmpty
              ? const Text('No check-ins recorded yet.')
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ...stats.map((s) {
                        final gate = s['gate']?.toString() ?? 'Unknown';
                        final count = int.tryParse(s['count']?.toString() ?? '0') ?? 0;
                        final total = stats.fold<int>(
                          0,
                          (sum, s) => sum + (int.tryParse(s['count']?.toString() ?? '0') ?? 0),
                        );
                        final percentage = total > 0 ? (count / total * 100).round() : 0;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(gate, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  Text('$count check-ins', style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold)),
                                ],
                              ),
                              const SizedBox(height: 4),
                              LinearProgressIndicator(
                                value: percentage / 100,
                                backgroundColor: Colors.grey[200],
                                valueColor: const AlwaysStoppedAnimation<Color>(Colors.indigo),
                              ),
                              const SizedBox(height: 2),
                              Text('$percentage% of total', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                            ],
                          ),
                        );
                      }),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Check-ins:', style: TextStyle(fontWeight: FontWeight.bold)),
                          Text(
                            stats.fold<int>(0, (sum, s) => sum + (int.tryParse(s['count']?.toString() ?? '0') ?? 0)).toString(),
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo, fontSize: 18),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load gate stats: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminService = context.watch<AdminService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Events'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              setState(() {
                _statusFilter = value == 'all' ? null : value.toUpperCase();
              });
              _loadEvents();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'all', child: Text('All Events')),
              const PopupMenuItem(value: 'published', child: Text('Published')),
              const PopupMenuItem(value: 'draft', child: Text('Draft')),
              const PopupMenuItem(value: 'cancelled', child: Text('Cancelled')),
              const PopupMenuItem(value: 'completed', child: Text('Completed')),
              const PopupMenuItem(value: 'archived', child: Text('Archived')),
            ],
          ),
        ],
      ),
      body: PaginatedListView<Event>(
        // Key is important to force rebuild/reload when filter changes
        key: ValueKey(_statusFilter), 
        fetchPage: (page) => adminService.fetchAllEventsPaginated(
          page: page, 
          status: _statusFilter,
          limit: 15
        ),
        itemBuilder: (context, event, index) => _buildEventCard(context, event),
        emptyState: const Center(child: Text('No events found')),
      ),
    );
  }

  Widget _buildEventCard(BuildContext context, Event event) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, '/events/${event.id}'),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (event.bannerImageUrl != null)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                child: Image.network(
                  event.bannerImageUrl!,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 150,
                      color: Colors.grey[300],
                      child: const Icon(Icons.event, size: 50),
                    );
                  },
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          event.title,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                      _buildStatusChip(event.status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          event.venue,
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        DateFormat('MMM dd, yyyy').format(event.startDate),
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  if (event.ticketTiers != null && event.ticketTiers!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.confirmation_number, size: 16, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Text(
                          '${event.ticketTiers!.length} ticket tiers',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _showGateStats(context, event),
                        icon: const Icon(Icons.bar_chart, size: 18),
                        label: const Text('Gate Stats'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.indigo,
                          side: const BorderSide(color: Colors.indigo),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => _showIssueTicket(context, event),
                        icon: const Icon(Icons.card_giftcard, size: 18),
                        label: const Text('Gift'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.purple,
                          side: const BorderSide(color: Colors.purple),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    switch (status) {
      case 'PUBLISHED':
        color = Colors.green;
        break;
      case 'DRAFT':
        color = Colors.orange;
        break;
      case 'CANCELLED':
        color = Colors.red;
        break;
      case 'COMPLETED':
        color = Colors.blue;
        break;
      case 'ARCHIVED':
        color = Colors.grey;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}
