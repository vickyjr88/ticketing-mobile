import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../services/user_service.dart';
import '../models/ticket.dart';

class TicketDetailScreen extends StatefulWidget {
  final String ticketId;

  const TicketDetailScreen({super.key, required this.ticketId});

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  Ticket? _ticket;
  String? _qrCode;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTicketData();
  }

  Future<void> _loadTicketData() async {
    setState(() => _isLoading = true);

    final userService = context.read<UserService>();
    
    // Get ticket details
    final ticket = await userService.getTicket(widget.ticketId);

    // Get QR code
    final qrCode = await userService.getTicketQRCode(widget.ticketId);

    if (mounted) {
      setState(() {
        _ticket = ticket;
        _qrCode = qrCode;
        _isLoading = false;
      });
    }
  }

  Future<void> _handleShare() async {
    if (_qrCode == null) return;

    await Share.share(
      'My ticket for ${_ticket?.eventTitle}\nTicket ID: ${widget.ticketId}',
      subject: 'Event Ticket',
    );
  }

  Future<void> _handleTransfer() async {
    final emailController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Transfer Ticket'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter the email address of the person you want to transfer this ticket to. This action cannot be undone.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Form(
              key: formKey,
              child: TextFormField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'Recipient Email',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an email';
                  }
                  if (!RegExp(r'\S+@\S+\.\S+').hasMatch(value)) {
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
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Transfer'),
          ),
        ],
      ),
    );

    if (result == true) {
      final email = emailController.text.trim();
      
      setState(() => _isLoading = true);
      try {
        await context.read<UserService>().transferTicket(widget.ticketId, email);
        
        if (!mounted) return;
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ticket transferred successfully to $email'),
            backgroundColor: Colors.green,
          ),
        );
        
        // Return to previous screen as they no longer own the ticket
        Navigator.pop(context);
        
      } catch (e) {
        if (!mounted) return;
        
        setState(() => _isLoading = false);
        
        String message = 'Transfer failed';
        if (e.toString().contains('Recipient with email')) {
          message = 'Recipient email not found';
        } else if (e.toString().contains('yourself')) {
          message = 'Cannot transfer to yourself';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Ticket Details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_ticket == null || _qrCode == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Ticket Details')),
        body: const Center(child: Text('Ticket not found')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ticket Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _handleShare,
            tooltip: 'Share',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Status Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: _ticket!.isCheckedIn
                  ? Colors.green.withOpacity(0.1)
                  : Theme.of(context).colorScheme.primaryContainer,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _ticket!.status == 'POOL' 
                        ? Icons.card_giftcard 
                        : (_ticket!.isCheckedIn ? Icons.check_circle : Icons.confirmation_number),
                    color: _ticket!.status == 'POOL'
                        ? Colors.purple
                        : (_ticket!.isCheckedIn ? Colors.green : Theme.of(context).colorScheme.primary),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _ticket!.status == 'POOL' 
                        ? 'In Lottery Pool' 
                        : (_ticket!.isCheckedIn ? 'Checked In' : 'Valid Ticket'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: _ticket!.status == 'POOL'
                          ? Colors.purple
                          : (_ticket!.isCheckedIn ? Colors.green : Theme.of(context).colorScheme.primary),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // QR Code
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        QrImageView(
                          data: _qrCode!,
                          version: QrVersions.auto,
                          size: 250.0,
                          backgroundColor: Colors.white,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Show this QR code at the entrance',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Ticket Information
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ticket Information',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 16),
                          _buildInfoRow('Event', _ticket!.eventTitle),
                          const Divider(height: 24),
                          _buildInfoRow('Ticket ID', _ticket!.id.substring(0, 16) + '...'),
                          const Divider(height: 24),
                          _buildInfoRow(
                            'Status',
                            _ticket!.isCheckedIn ? 'Checked In' : 'Not Checked In',
                          ),
                          if (_ticket!.isCheckedIn && _ticket!.checkedInAt != null) ...[
                            const Divider(height: 24),
                            _buildInfoRow(
                              'Checked In At',
                              DateFormat('MMM dd, yyyy HH:mm').format(_ticket!.checkedInAt!),
                            ),
                          ],
                          if (_ticket!.checkedInBy != null) ...[
                            const Divider(height: 24),
                            _buildInfoRow('Checked In By', _ticket!.checkedInBy!),
                          ],
                          if (_ticket!.userName != null) ...[
                            const Divider(height: 24),
                            _buildInfoRow('Guest Name', _ticket!.userName!),
                          ],
                          if (_ticket!.userEmail != null) ...[
                            const Divider(height: 24),
                            _buildInfoRow('Email', _ticket!.userEmail!),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Important Notice
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.orange.withOpacity(0.3)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, color: Colors.orange),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Important',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange[900],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'This QR code is unique to your ticket. Do not share it with others as it can only be used once.',
                                style: TextStyle(
                                  color: Colors.orange[900],
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Action Buttons
                  if (!_ticket!.isCheckedIn) ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _handleShare,
                            icon: const Icon(Icons.share),
                            label: const Text('Share'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _handleTransfer,
                            icon: const Icon(Icons.send),
                            label: const Text('Transfer'),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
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
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
