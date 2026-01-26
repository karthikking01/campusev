import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_models/shared_models.dart';
import '../../services/auth_service.dart';
import '../../services/ride_service.dart';
import '../../core/mock_data.dart';
import '../widgets/priority_selector.dart';

/// Map-centric ride tracking screen for students.
/// Features:
/// - Full-screen Google Maps background
/// - Collapsible bottom sheet with booking form (collapsed) and ride status (expanded)
class RideTrackingScreen extends ConsumerStatefulWidget {
  const RideTrackingScreen({super.key});

  @override
  ConsumerState<RideTrackingScreen> createState() => _RideTrackingScreenState();
}

class _RideTrackingScreenState extends ConsumerState<RideTrackingScreen> {
  String? _pickup;
  String? _drop;
  String _priority = 'standard';
  bool _hasLuggage = false;
  String? _activeRideId;
  final int _userTrustScore = 85;

  @override
  Widget build(BuildContext context) {
    return LiveTrackingMapScreen(
      title: 'CampusEV Student',
      onLogout: () => ref.read(authProvider.notifier).signOut(),
      isDriver: false, // Student app checks student location
      collapsedContentBuilder: (data) => _buildCollapsedContent(data),
      expandedContentBuilder: (data) => _buildExpandedContent(),
    );
  }

  Widget _buildCollapsedContent(MockLocationData? data) {
    // If there's an active ride, show ride status in collapsed view
    if (_activeRideId != null) {
      return StreamBuilder<RideRequest>(
        stream: ref.watch(rideServiceProvider).trackRide(_activeRideId!),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final ride = snapshot.data!;
          return _buildRideStatusCollapsed(ride, data);
        },
      );
    }

    // No active ride - show booking prompt
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.blue.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.directions_car, color: Colors.blue.shade700, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Where to?',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Tap to book a ride',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRideStatusCollapsed(RideRequest ride, MockLocationData? data) {
    IconData icon;
    Color color;
    String title;
    String subtitle;

    switch (ride.status) {
      case 'pending':
        icon = Icons.search;
        color = Colors.orange;
        title = 'Finding Driver...';
        subtitle = 'Looking for nearby drivers';
        break;
      case 'accepted':
        icon = Icons.directions_car;
        color = Colors.green;
        title = 'Driver on the way';
        subtitle = data != null ? '${data.eta.inMinutes} min away' : 'Arriving soon';
        break;
      case 'completed':
        icon = Icons.check_circle;
        color = Colors.teal;
        title = 'Ride Completed!';
        subtitle = '+5 trust points earned';
        break;
      case 'cancelled':
        icon = Icons.cancel;
        color = Colors.red;
        title = 'Ride Cancelled';
        subtitle = 'Tap to book another';
        break;
      default:
        icon = Icons.info;
        color = Colors.grey;
        title = ride.status.toUpperCase();
        subtitle = 'Status update';
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text(subtitle, style: TextStyle(color: Colors.grey.shade600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandedContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Trust Score Header
        Card(
          color: Colors.blue.shade50,
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                const Icon(Icons.verified_user, color: Colors.blue),
                const SizedBox(width: 8),
                Text('Trust Score: $_userTrustScore', style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Active Ride or Booking Form
        if (_activeRideId != null)
          _buildActiveRideSection()
        else
          _buildBookingForm(),

        const SizedBox(height: 80), // Bottom padding
      ],
    );
  }

  Widget _buildBookingForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Book a Ride', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),

        // Pickup Dropdown
        DropdownButtonFormField<String>(
          decoration: const InputDecoration(
            labelText: 'Pickup Location',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.my_location, color: Colors.green),
          ),
          value: _pickup,
          items: mockStops.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (val) => setState(() => _pickup = val),
        ),
        const SizedBox(height: 12),

        // Drop Dropdown
        DropdownButtonFormField<String>(
          decoration: const InputDecoration(
            labelText: 'Drop Location',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.location_on, color: Colors.red),
          ),
          value: _drop,
          items: mockStops.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (val) => setState(() => _drop = val),
        ),
        const SizedBox(height: 16),

        // Priority Selector
        PrioritySelector(
          currentTrustScore: _userTrustScore,
          hasLuggage: _hasLuggage,
          onPriorityChanged: (val) => setState(() => _priority = val),
          onLuggageChanged: (val) => setState(() => _hasLuggage = val),
        ),
        const SizedBox(height: 24),

        // Book Button
        SizedBox(
          width: double.infinity,
          height: 56,
          child: FilledButton.icon(
            icon: const Icon(Icons.search),
            label: const Text('FIND RIDE', style: TextStyle(fontSize: 16)),
            onPressed: (_pickup == null || _drop == null) ? null : _submitRideRequest,
          ),
        ),
      ],
    );
  }

  Future<void> _submitRideRequest() async {
    final userEmail = ref.read(authProvider).email ?? 'Guest';
    final request = RideRequest(
      id: '',
      studentId: userEmail,
      studentName: userEmail.split('@')[0],
      pickup: _pickup!,
      drop: _drop!,
      priorityScore: _priority == 'high' ? 100.0 : 10.0,
      status: 'pending',
      createdAt: DateTime.now(),
      isMedical: _priority == 'medical',
      hasLuggage: _hasLuggage,
    );

    try {
      final id = await ref.read(rideServiceProvider).requestRide(request);
      if (mounted) {
        setState(() => _activeRideId = id);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request Sent! Looking for driver...')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Widget _buildActiveRideSection() {
    return StreamBuilder<RideRequest>(
      stream: ref.watch(rideServiceProvider).trackRide(_activeRideId!),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Text('Error: ${snapshot.error}');
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        final ride = snapshot.data!;
        return _buildRideStatusCard(ride);
      },
    );
  }

  Widget _buildRideStatusCard(RideRequest ride) {
    switch (ride.status) {
      case 'pending':
        return _buildStatusCard(
          color: Colors.orange,
          icon: Icons.search,
          title: 'Finding a Driver...',
          subtitle: '${ride.pickup} → ${ride.drop}',
          child: Column(
            children: [
              const LinearProgressIndicator(),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                icon: const Icon(Icons.cancel),
                label: const Text('Cancel Request (-3 pts)'),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                onPressed: () => _cancelRide(ride),
              ),
            ],
          ),
        );

      case 'accepted':
        return _buildStatusCard(
          color: Colors.green,
          icon: Icons.check_circle,
          title: 'Driver Accepted!',
          subtitle: 'Your driver is on the way',
          child: const Text('Track your driver on the map above'),
        );

      case 'completed':
        return _buildStatusCard(
          color: Colors.teal,
          icon: Icons.celebration,
          title: 'Ride Completed!',
          subtitle: '+5 trust points earned',
          child: FilledButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Book Another Ride'),
            onPressed: _resetBooking,
          ),
        );

      case 'cancelled':
        return _buildStatusCard(
          color: Colors.red,
          icon: Icons.cancel,
          title: 'Ride Cancelled',
          subtitle: 'Driver cancelled your ride',
          child: FilledButton.icon(
            icon: const Icon(Icons.refresh),
            label: const Text('Book Another'),
            onPressed: _resetBooking,
          ),
        );

      default:
        return _buildStatusCard(
          color: Colors.grey,
          icon: Icons.info,
          title: 'Status: ${ride.status}',
          subtitle: '${ride.pickup} → ${ride.drop}',
        );
    }
  }

  Widget _buildStatusCard({
    required Color color,
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? child,
  }) {
    return Card(
      color: color.withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color.withOpacity(0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: color)),
                      Text(subtitle, style: TextStyle(color: Colors.grey.shade700)),
                    ],
                  ),
                ),
              ],
            ),
            if (child != null) ...[
              const SizedBox(height: 16),
              child,
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _cancelRide(RideRequest ride) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Ride?'),
        content: const Text('Cancelling will deduct 3 points from your trust score.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel Ride'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final userEmail = ref.read(authProvider).email ?? 'Guest';
      await ref.read(rideServiceProvider).cancelRide(_activeRideId!, userEmail);
      if (mounted) {
        _resetBooking();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ride cancelled. -3 trust points.')),
        );
      }
    }
  }

  void _resetBooking() {
    setState(() {
      _activeRideId = null;
      _pickup = null;
      _drop = null;
      _priority = 'standard';
      _hasLuggage = false;
    });
  }
}
