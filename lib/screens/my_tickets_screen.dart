import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/user_service.dart';
import '../models/ticket.dart';

class MyTicketsScreen extends StatefulWidget {
  const MyTicketsScreen({super.key});

  @override
  State<MyTicketsScreen> createState() => _MyTicketsScreenState();
}

class _MyTicketsScreenState extends State<MyTicketsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UserService>().fetchMyTickets();
    });
  }

  @override
  Widget build(BuildContext context) {
    final userService = context.watch<UserService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tickets'),
      ),
      body: userService.isLoading
          ? const Center(child: CircularProgressIndicator())
          : userService.myTickets.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.confirmation_number_outlined,
                        size: 80,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No tickets yet',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Purchase tickets to see them here',
                        style: TextStyle(color: Colors.grey[500]),
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: () => Navigator.pushNamed(context, '/browse-events'),
                        icon: const Icon(Icons.explore),
                        label: const Text('Browse Events'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => context.read<UserService>().fetchMyTickets(),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: userService.myTickets.length,
                    itemBuilder: (context, index) {
                      final ticket = userService.myTickets[index];
                      return _buildTicketCard(context, ticket);
                    },
                  ),
                ),
    );
  }

  Widget _buildTicketCard(BuildContext context, Ticket ticket) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          Navigator.pushNamed(context, '/tickets/${ticket.id}');
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ticket.isCheckedIn
                          ? Colors.green.withOpacity(0.1)
                          : Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      ticket.isCheckedIn
                          ? Icons.check_circle
                          : Icons.confirmation_number,
                      color: ticket.isCheckedIn
                          ? Colors.green
                          : Theme.of(context).colorScheme.primary,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ticket.eventTitle,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Ticket #${ticket.id.substring(0, 8)}',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.qr_code,
                    color: Colors.grey[400],
                    size: 32,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Divider(color: Colors.grey[300]),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildTicketInfo(
                      'Status',
                      ticket.isCheckedIn ? 'Checked In' : 'Not Checked In',
                      ticket.isCheckedIn ? Colors.green : Colors.blue,
                    ),
                  ),
                  if (ticket.isCheckedIn && ticket.checkedInAt != null)
                    Expanded(
                      child: _buildTicketInfo(
                        'Checked In',
                        DateFormat('MMM dd, HH:mm').format(ticket.checkedInAt!),
                        Colors.grey,
                      ),
                    ),
                ],
              ),
              if (ticket.userName != null) ...[
                const SizedBox(height: 8),
                _buildTicketInfo('Guest', ticket.userName!, Colors.grey),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTicketInfo(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
