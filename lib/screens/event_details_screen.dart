import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/admin_service.dart';
import '../models/event.dart';
import 'edit_event_screen.dart';
import 'admin_lottery_screen.dart';

class EventDetailsScreen extends StatefulWidget {
  final String eventId;

  const EventDetailsScreen({super.key, required this.eventId});

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  Event? _event;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEvent();
  }

  Future<void> _loadEvent() async {
    setState(() => _isLoading = true);
    final event = await context.read<AdminService>().fetchEventDetails(widget.eventId);
    setState(() {
      _event = event;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Event Details'),
        actions: _event != null
            ? [
                PopupMenuButton<String>(
                  onSelected: _handleAdminAction,
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit, color: Colors.blue),
                          SizedBox(width: 8),
                          Text('Edit Event'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'status',
                      child: Row(
                        children: [
                          Icon(Icons.transform, color: Colors.orange),
                          SizedBox(width: 8),
                          Text('Change Status'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Delete Event'),
                        ],
                      ),
                    ),
                    if (_event != null && _event!.lotteryEnabled)
                      const PopupMenuItem(
                        value: 'lottery',
                        child: Row(
                          children: [
                            Icon(Icons.casino, color: Colors.purple),
                            SizedBox(width: 8),
                            Text('Manage Lottery'),
                          ],
                        ),
                      ),
                    const PopupMenuItem(
                      value: 'gates',
                      child: Row(
                        children: [
                          Icon(Icons.door_front_door, color: Colors.blueGrey),
                          SizedBox(width: 8),
                          Text('Manage Gates'),
                        ],
                      ),
                    ),
                  ],
                ),
              ]
            : null,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _event == null
              ? const Center(child: Text('Event not found'))
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_event!.bannerImageUrl != null)
                        Image.network(
                          _event!.bannerImageUrl!,
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              height: 200,
                              color: Colors.grey[300],
                              child: const Icon(Icons.event, size: 80),
                            );
                          },
                        ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _event!.title,
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 16),
                            _buildInfoRow(
                              Icons.location_on,
                              'Venue',
                              _event!.venue,
                            ),
                            const SizedBox(height: 8),
                            _buildInfoRow(
                              Icons.calendar_today,
                              'Start Date',
                              DateFormat('MMM dd, yyyy HH:mm').format(_event!.startDate),
                            ),
                            const SizedBox(height: 8),
                            _buildInfoRow(
                              Icons.event,
                              'End Date',
                              DateFormat('MMM dd, yyyy HH:mm').format(_event!.endDate),
                            ),
                            const SizedBox(height: 8),
                            _buildInfoRow(
                              Icons.info,
                              'Status',
                              _event!.status,
                            ),
                            if (_event!.lotteryEnabled) ...[
                              const SizedBox(height: 8),
                              _buildInfoRow(
                                Icons.card_giftcard,
                                'Lottery',
                                'Enabled',
                              ),
                            ],
                            const SizedBox(height: 24),
                            Text(
                              'Description',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _event!.description,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            if (_event!.ticketTiers != null && _event!.ticketTiers!.isNotEmpty) ...[
                              const SizedBox(height: 24),
                              Text(
                                'Ticket Tiers',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              const SizedBox(height: 12),
                              ..._event!.ticketTiers!.map((tier) => _buildTierCard(tier)),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  void _handleAdminAction(String action) {
    switch (action) {
      case 'edit':
        _editEvent();
        break;
      case 'status':
        _changeStatus();
        break;
      case 'delete':
        _confirmDelete();
        break;
      case 'lottery':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AdminLotteryScreen(event: _event!),
          ),
        );
        break;
      case 'gates':
        Navigator.pushNamed(context, '/event-gates/${_event!.id}');
        break;
    }
  }

  Future<void> _editEvent() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditEventScreen(event: _event!),
      ),
    );

    if (result == true) {
      _loadEvent();
    }
  }

  Future<void> _changeStatus() async {
    final statuses = ['DRAFT', 'PUBLISHED', 'CANCELLED', 'COMPLETED', 'ARCHIVED'];
    String? selectedStatus = _event!.status;

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Status'),
        content: StatefulBuilder(
          builder: (context, setState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: statuses
                  .map(
                    (status) => RadioListTile<String>(
                      title: Text(status),
                      value: status,
                      groupValue: selectedStatus,
                      onChanged: (value) {
                        setState(() => selectedStatus = value);
                      },
                    ),
                  )
                  .toList(),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, selectedStatus),
            child: const Text('Update'),
          ),
        ],
      ),
    );

    if (result != null && result != _event!.status) {
      setState(() => _isLoading = true);
      final success = await context
          .read<AdminService>()
          .updateEventStatus(_event!.id, result);

      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Status updated successfully')),
          );
          _loadEvent();
        }
      } else {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to update status')),
          );
        }
      }
    }
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Event'),
        content: const Text(
            'Are you sure you want to delete this event? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      final success =
          await context.read<AdminService>().deleteEvent(_event!.id);

      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Event deleted successfully')),
          );
          Navigator.pop(context, true); // Return true to refresh list
        }
      } else {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to delete event')),
          );
        }
      }
    }
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        Expanded(
          child: Text(value),
        ),
      ],
    );
  }

  Widget _buildTierCard(TicketTier tier) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    tier.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    tier.category,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Price',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                    Text(
                      _formatCurrency(tier.price),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Available',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                    Text(
                      '${tier.remainingQuantity} / ${tier.initialQuantity}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: tier.soldPercentage / 100,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(
                tier.soldPercentage > 80 ? Colors.red : Colors.green,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${tier.soldPercentage.toStringAsFixed(1)}% sold',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
            const Divider(),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _issueCompTicket(tier),
                icon: const Icon(Icons.confirmation_number_outlined),
                label: const Text('Issue Comp Ticket'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _issueCompTicket(TicketTier tier) async {
    final emailController = TextEditingController();
    final qtyController = TextEditingController(text: '1');
    bool isProcessing = false;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Issue Complimentary Ticket'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Tier: ${tier.name}'),
              const SizedBox(height: 16),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'Recipient Email',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: qtyController,
                decoration: const InputDecoration(
                  labelText: 'Quantity',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.numbers),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isProcessing
                  ? null
                  : () async {
                      if (emailController.text.isEmpty) return;
                      setState(() => isProcessing = true);
                      
                      try {
                        final success = await context
                            .read<AdminService>()
                            .issueComplimentaryTicket(
                              eventId: widget.eventId,
                              tierId: tier.id,
                              email: emailController.text.trim(),
                              quantity: int.tryParse(qtyController.text) ?? 1,
                            );

                        if (context.mounted) {
                           Navigator.pop(context);
                           if (success) {
                             ScaffoldMessenger.of(context).showSnackBar(
                               const SnackBar(content: Text('Ticket issued successfully')),
                             );
                             _loadEvent(); // Refresh stats
                           } else {
                             ScaffoldMessenger.of(context).showSnackBar(
                               const SnackBar(content: Text('Failed to issue ticket'), backgroundColor: Colors.red),
                             );
                           }
                        }
                      } catch (e) {
                         if (context.mounted) {
                           setState(() => isProcessing = false);
                         }
                      }
                    },
              child: isProcessing 
                 ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                 : const Text('Issue'),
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
