import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/admin_service.dart';
import '../models/gate.dart';
import '../models/gate_assignment.dart';
import '../models/event.dart';
import '../models/user.dart';

class EventGatesScreen extends StatefulWidget {
  final String eventId;

  const EventGatesScreen({super.key, required this.eventId});

  @override
  State<EventGatesScreen> createState() => _EventGatesScreenState();
}

class _EventGatesScreenState extends State<EventGatesScreen> {
  Event? _event;
  List<GateAssignment> _assignments = [];
  List<Gate> _allGates = [];
  List<User> _scanners = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    final adminService = context.read<AdminService>();
    
    final results = await Future.wait([
      adminService.fetchEventDetails(widget.eventId),
      adminService.fetchEventGates(widget.eventId),
      adminService.fetchGates(includeInactive: false),
      adminService.fetchScanners(),
    ]);

    if (mounted) {
      setState(() {
        _event = results[0] as Event?;
        _assignments = results[1] as List<GateAssignment>;
        _allGates = results[2] as List<Gate>;
        _scanners = results[3] as List<User>;
        _isLoading = false;
      });
    }
  }

  List<Gate> get _availableGates {
    final assignedGateIds = _assignments.map((a) => a.gateId).toSet();
    return _allGates.where((g) => !assignedGateIds.contains(g.id)).toList();
  }

  Future<void> _assignGate(Gate gate) async {
    final assignment = await context.read<AdminService>().assignGateToEvent(
          gateId: gate.id,
          eventId: widget.eventId,
        );
    if (assignment != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${gate.name} assigned to event')),
      );
      _loadData();
    }
  }

  Future<void> _removeAssignment(GateAssignment assignment) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Gate'),
        content: Text(
          'Remove "${assignment.gate?.name ?? 'this gate'}" from this event?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final success = await context
          .read<AdminService>()
          .removeGateFromEvent(assignment.id);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gate removed from event')),
        );
        _loadData();
      }
    }
  }

  Future<void> _showScannerPicker(GateAssignment assignment) async {
    final selectedScannerId = await showModalBottomSheet<String?>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _ScannerPickerSheet(
        scanners: _scanners,
        currentScannerId: assignment.scannerId,
      ),
    );

    if (selectedScannerId != null && mounted) {
      bool success;
      if (selectedScannerId.isEmpty) {
        // Remove scanner
        success = await context
            .read<AdminService>()
            .removeScannerFromGate(assignment.id);
      } else {
        // Assign scanner
        success = await context
            .read<AdminService>()
            .assignScannerToGate(assignment.id, selectedScannerId);
      }
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              selectedScannerId.isEmpty
                  ? 'Scanner removed from gate'
                  : 'Scanner assigned to gate',
            ),
          ),
        );
        _loadData();
      }
    }
  }

  void _showAddGatesSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _AddGatesSheet(
        availableGates: _availableGates,
        onGateSelected: (gate) {
          Navigator.pop(context);
          _assignGate(gate);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_event?.title ?? 'Event Gates'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Event Info Card
                  if (_event != null) _buildEventInfoCard(),
                  const SizedBox(height: 16),

                  // Available Gates Section
                  if (_availableGates.isNotEmpty) ...[
                    _buildSectionHeader('Add Gates', onAction: _showAddGatesSheet),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _availableGates.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final gate = _availableGates[index];
                          return ActionChip(
                            avatar: const Icon(Icons.add, size: 18),
                            label: Text(gate.name),
                            onPressed: () => _assignGate(gate),
                            backgroundColor: Colors.blue.shade50,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Assigned Gates Section
                  _buildSectionHeader(
                    'Assigned Gates (${_assignments.length})',
                  ),
                  const SizedBox(height: 12),
                  if (_assignments.isEmpty)
                    _buildEmptyState()
                  else
                    ..._assignments.map(_buildAssignmentCard),
                ],
              ),
            ),
      floatingActionButton: _availableGates.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _showAddGatesSheet,
              icon: const Icon(Icons.add),
              label: const Text('Add Gate'),
            )
          : null,
    );
  }

  Widget _buildEventInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade600, Colors.purple.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _event!.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _event!.status,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.calendar_today, size: 16, color: Colors.white70),
              const SizedBox(width: 6),
              Text(
                _formatDate(_event!.startDate),
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(width: 16),
              const Icon(Icons.location_on, size: 16, color: Colors.white70),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _event!.venue,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.door_front_door, size: 16, color: Colors.white70),
              const SizedBox(width: 6),
              Text(
                '${_assignments.length} gates assigned',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, {VoidCallback? onAction}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (onAction != null)
          TextButton(
            onPressed: onAction,
            child: const Text('View All'),
          ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(
            Icons.door_front_door_outlined,
            size: 48,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
          Text(
            'No gates assigned yet',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add gates to manage scanner assignments',
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssignmentCard(GateAssignment assignment) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.door_front_door, color: Colors.blue),
        ),
        title: Text(
          assignment.gate?.name ?? 'Unknown Gate',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: assignment.scanner != null
            ? Row(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.person, size: 14, color: Colors.green),
                        const SizedBox(width: 4),
                        Text(
                          assignment.scanner!.fullName,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.green,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'No Scanner',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.person_add),
                  title: const Text('Assign Scanner'),
                  subtitle: Text(
                    assignment.scanner != null
                        ? 'Change: ${assignment.scanner!.fullName}'
                        : 'Select a scanner for this gate',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showScannerPicker(assignment),
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text(
                    'Remove from Event',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () => _removeAssignment(assignment),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

// Scanner Picker Bottom Sheet
class _ScannerPickerSheet extends StatelessWidget {
  final List<User> scanners;
  final String? currentScannerId;

  const _ScannerPickerSheet({
    required this.scanners,
    this.currentScannerId,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Assign Scanner',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(),
          ListTile(
            leading: const CircleAvatar(
              backgroundColor: Colors.grey,
              child: Icon(Icons.person_off, color: Colors.white),
            ),
            title: const Text('No Scanner'),
            subtitle: const Text('Remove scanner assignment'),
            selected: currentScannerId == null,
            onTap: () => Navigator.pop(context, ''),
          ),
          const Divider(),
          Expanded(
            child: scanners.isEmpty
                ? const Center(
                    child: Text('No scanners available'),
                  )
                : ListView.builder(
                    itemCount: scanners.length,
                    itemBuilder: (context, index) {
                      final scanner = scanners[index];
                      final isSelected = scanner.id == currentScannerId;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isSelected
                              ? Colors.blue
                              : Colors.blue.shade100,
                          child: Text(
                            scanner.firstName[0].toUpperCase(),
                            style: TextStyle(
                              color: isSelected ? Colors.white : Colors.blue,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(scanner.fullName),
                        subtitle: Text(scanner.email),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle, color: Colors.green)
                            : null,
                        selected: isSelected,
                        onTap: () => Navigator.pop(context, scanner.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// Add Gates Bottom Sheet
class _AddGatesSheet extends StatelessWidget {
  final List<Gate> availableGates;
  final Function(Gate) onGateSelected;

  const _AddGatesSheet({
    required this.availableGates,
    required this.onGateSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      height: MediaQuery.of(context).size.height * 0.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Add Gate to Event',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(),
          Expanded(
            child: availableGates.isEmpty
                ? const Center(
                    child: Text('All gates are already assigned'),
                  )
                : ListView.builder(
                    itemCount: availableGates.length,
                    itemBuilder: (context, index) {
                      final gate = availableGates[index];
                      return ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.door_front_door,
                            color: Colors.blue,
                          ),
                        ),
                        title: Text(gate.name),
                        subtitle: gate.description != null
                            ? Text(
                                gate.description!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              )
                            : null,
                        trailing: const Icon(Icons.add_circle_outline),
                        onTap: () => onGateSelected(gate),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
