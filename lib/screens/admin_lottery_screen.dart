import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/admin_service.dart';
import '../models/event.dart';

class AdminLotteryScreen extends StatefulWidget {
  final Event event;

  const AdminLotteryScreen({super.key, required this.event});

  @override
  State<AdminLotteryScreen> createState() => _AdminLotteryScreenState();
}

class _AdminLotteryScreenState extends State<AdminLotteryScreen> {
  bool _isLoading = true;
  bool _isProcessing = false;
  Map<String, dynamic>? _stats;
  List<Map<String, dynamic>> _winners = [];
  final TextEditingController _emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final service = context.read<AdminService>();
    final stats = await service.fetchLotteryStats(widget.event.id);
    final winners = await service.fetchLotteryWinners(widget.event.id);

    if (mounted) {
      setState(() {
        _stats = stats;
        _winners = winners;
        _isLoading = false;
      });
    }
  }

  Future<void> _runDraw() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Run Lottery Draw?'),
        content: const Text(
          'This will randomly select winners for available tickets. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Run Draw'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isProcessing = true);
      final result = await context.read<AdminService>().runLotteryDraw(widget.event.id);
      
      if (mounted) {
        setState(() => _isProcessing = false);
        if (result != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Draw complete! ${result['winners']} winners selected.')),
          );
          _loadData();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to run draw. Ensure there are entries and pool tickets.')),
          );
        }
      }
    }
  }

  Future<void> _allocateManually() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) return;

    if (!RegExp(r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+").hasMatch(email)) {
       ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid email')),
      );
      return;
    }

    setState(() => _isProcessing = true);
    final success = await context.read<AdminService>().allocateTicketManually(
      widget.event.id,
      email,
    );

    if (mounted) {
      setState(() => _isProcessing = false);
      if (success) {
        _emailController.clear();
        FocusScope.of(context).unfocus();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ticket allocated to $email')),
        );
        _loadData();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Allocation failed. Check if user exists or ticket already won.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Lottery'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Stats Cards
                    Row(
                      children: [
                        _buildStatCard('Entries', '${_stats?['totalEntries'] ?? 0}', Colors.blue, Icons.people),
                        const SizedBox(width: 12),
                        _buildStatCard('Prizes', '${_stats?['availableTickets'] ?? 0}', Colors.purple, Icons.card_giftcard),
                        const SizedBox(width: 12),
                        _buildStatCard('Winners', '${_stats?['totalWinners'] ?? 0}', Colors.orange, Icons.emoji_events),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Actions
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Actions',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: (_isProcessing || (_stats?['totalEntries'] ?? 0) == 0) ? null : _runDraw,
                                icon: const Icon(Icons.play_arrow),
                                label: const Text('Run Random Draw'),
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Manual Allocation (Social Media)',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            const Text('Directly award a ticket to a user by email:', style: TextStyle(color: Colors.grey)),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _emailController,
                                    decoration: const InputDecoration(
                                      hintText: 'User Email',
                                      border: OutlineInputBorder(),
                                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton.filled(
                                  onPressed: _isProcessing ? null : _allocateManually,
                                  icon: const Icon(Icons.send),
                                  tooltip: 'Allocate',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Winners List
                    Text(
                      'Winners List (${_winners.length})',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    if (_winners.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: Text('No winners yet')),
                      )
                    else
                      ListView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        shrinkWrap: true,
                        itemCount: _winners.length,
                        itemBuilder: (context, index) {
                          final winner = _winners[index];
                          final user = winner['user'] ?? {};
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.orange.withOpacity(0.2),
                                child: Text('#${index + 1}', style: const TextStyle(color: Colors.orange)),
                              ),
                              title: Text('${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'),
                              subtitle: Text(user['email'] ?? 'Unknown Email'),
                              trailing: const Icon(Icons.check_circle, color: Colors.green),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: color.withOpacity(0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
