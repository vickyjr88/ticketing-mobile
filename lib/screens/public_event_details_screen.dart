import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/user_service.dart';
import '../services/auth_service.dart';
import '../models/event.dart';

class PublicEventDetailsScreen extends StatefulWidget {
  final String eventId;

  const PublicEventDetailsScreen({super.key, required this.eventId});

  @override
  State<PublicEventDetailsScreen> createState() => _PublicEventDetailsScreenState();
}

class _PublicEventDetailsScreenState extends State<PublicEventDetailsScreen> {
  Event? _event;
  Map<String, List<TicketTier>> _tiers = {};
  bool _isLoading = true;
  bool _isEnteringLottery = false;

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
    
    if (event?.lotteryEnabled == true) {
      await userService.checkLotteryEligibility(widget.eventId);
    }

    setState(() {
      _event = event;
      _tiers = tiers;
      _isLoading = false;
    });
  }

  Future<void> _handleEnterLottery() async {
    setState(() => _isEnteringLottery = true);

    try {
      final success = await context.read<UserService>().enterLottery(widget.eventId);
      
      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Successfully entered the lottery!'),
            backgroundColor: Colors.green,
          ),
        );
        await _loadEventData(); // Refresh eligibility
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to enter lottery. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isEnteringLottery = false);
      }
    }
  }

  Future<void> _handleOptOutLottery() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Opt Out of Lottery'),
        content: const Text('Are you sure you want to withdraw from this lottery?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Opt Out'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isEnteringLottery = true);

    try {
      final success = await context.read<UserService>().optOutOfLottery(widget.eventId);
      
      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Successfully opted out of the lottery'),
            backgroundColor: Colors.orange,
          ),
        );
        await _loadEventData(); // Refresh eligibility
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to opt out. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isEnteringLottery = false);
      }
    }
  }

  Future<void> _handleJoinWaitlist(TicketTier tier) async {
    final emailController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isJoining = false;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Join Waitlist'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Get notified when more tickets for ${tier.name} become available.',
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 16),
              Form(
                key: formKey,
                child: TextFormField(
                  controller: emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.isEmpty || !value.contains('@')) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isJoining
                  ? null
                  : () async {
                      if (formKey.currentState!.validate()) {
                        setState(() => isJoining = true);
                        try {
                          await context.read<UserService>().joinWaitlist(
                                widget.eventId,
                                tier.id,
                                emailController.text.trim(),
                              );
                          if (context.mounted) Navigator.pop(context, true);
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to join: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                            setState(() => isJoining = false);
                          }
                        }
                      }
                    },
              child: Text(isJoining ? 'Joining...' : 'Notify Me'),
            ),
          ],
        ),
      ),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You have been added to the waitlist!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _handleAdopt(TicketTier tier) {
    final authService = context.read<AuthService>();
    if (!authService.isAuthenticated) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Login Required'),
          content: const Text('Please login to adopt a ticket.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/login');
              },
              child: const Text('Login'),
            ),
          ],
        ),
      );
      return;
    }

    Navigator.pushNamed(
      context, 
      '/adopt-ticket/${widget.eventId}/${tier.id}'
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Event Details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_event == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Event Details')),
        body: const Center(child: Text('Event not found')),
      );
    }

    final userService = context.watch<UserService>();
    final lotteryEligibility = userService.lotteryEligibility;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Event Details'),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner Image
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
                  // Title
                  Text(
                    _event!.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),

                  // Event Info
                  _buildInfoRow(Icons.location_on, _event!.venue),
                  const SizedBox(height: 8),
                  _buildInfoRow(
                    Icons.calendar_today,
                    DateFormat('MMM dd, yyyy HH:mm').format(_event!.startDate),
                  ),
                  const SizedBox(height: 8),
                  _buildInfoRow(
                    Icons.access_time,
                    'Ends: ${DateFormat('MMM dd, yyyy HH:mm').format(_event!.endDate)}',
                  ),

                  const SizedBox(height: 24),

                  // Description
                  Text(
                    'About',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _event!.description,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),

                  // Lottery Section
                  if (_event!.lotteryEnabled) ...[
                    const SizedBox(height: 24),
                    Card(
                      color: Colors.purple.withOpacity(0.1),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.card_giftcard, color: Colors.purple),
                                const SizedBox(width: 8),
                                Text(
                                  'Lottery Available',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.purple,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Enter for a chance to win free tickets!',
                              style: TextStyle(color: Colors.grey[700]),
                            ),
                            if (_event!.lotteryDrawDate != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Draw Date: ${DateFormat('MMM dd, yyyy HH:mm').format(_event!.lotteryDrawDate!)}',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            if (lotteryEligibility?['eligible'] == true)
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  onPressed: _isEnteringLottery ? null : _handleEnterLottery,
                                  icon: _isEnteringLottery
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                          ),
                                        )
                                      : const Icon(Icons.card_giftcard),
                                  label: Text(_isEnteringLottery ? 'Entering...' : 'Enter Lottery'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.purple,
                                  ),
                                ),
                              )
                            else if (lotteryEligibility?['eligible'] == false)
                              Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.check_circle, color: Colors.green),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'You have entered this lottery',
                                            style: TextStyle(
                                              color: Colors.green[900],
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed: _isEnteringLottery ? null : _handleOptOutLottery,
                                      icon: const Icon(Icons.exit_to_app),
                                      label: const Text('Opt Out of Lottery'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.red,
                                        side: BorderSide(color: Colors.red),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Ticket Tiers
                  const SizedBox(height: 24),
                  Text(
                    'Tickets',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),

                  if (_tiers.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text('No tickets available'),
                      ),
                    )
                  else
                    ..._tiers.entries.map((entry) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              entry.key,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          ...entry.value.map((tier) => _buildTierCard(tier)),
                          const SizedBox(height: 8),
                        ],
                      );
                    }).toList(),


                  const SizedBox(height: 24),

                  // Buy Tickets Button or Event Ended Message
                  if (_event != null && _event!.endDate.isAfter(DateTime.now()))
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          final authService = context.read<AuthService>();
                          if (!authService.isAuthenticated) {
                            // Show login prompt
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Login Required'),
                                content: const Text('Please login to purchase tickets.'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Cancel'),
                                  ),
                                  FilledButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      Navigator.pushNamed(context, '/login');
                                    },
                                    child: const Text('Login'),
                                  ),
                                ],
                              ),
                            );
                          } else {
                            Navigator.pushNamed(context, '/checkout/${widget.eventId}');
                          }
                        },
                        icon: const Icon(Icons.shopping_cart),
                        label: const Text('Buy Tickets'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    )
                  else if (_event != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.event_busy, color: Colors.red[700]),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'This event has ended. Ticket sales are closed.',
                              style: TextStyle(
                                color: Colors.red[900],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    );
  }

  Widget _buildTierCard(TicketTier tier) {
    final isAvailable = tier.remainingQuantity > 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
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
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${tier.remainingQuantity} / ${tier.initialQuantity} available',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (isAvailable) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Available',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ] else ...[
              FilledButton.icon(
                onPressed: () => _handleJoinWaitlist(tier),
                icon: const Icon(Icons.notifications_active, size: 16),
                label: const Text('Waitlist'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
            if (_event?.lotteryEnabled == true && isAvailable) ...[
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => _handleAdopt(tier),
                icon: const Icon(Icons.volunteer_activism, color: Colors.orange),
                tooltip: 'Adopt a Ticket',
              ),
            ],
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
