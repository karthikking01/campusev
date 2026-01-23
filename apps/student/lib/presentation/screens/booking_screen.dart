import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/mock_data.dart'; // We will create this
import '../widgets/priority_selector.dart';

class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({super.key});

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  String? _pickup;
  String? _drop;
  String _priority = 'standard';
  bool _hasLuggage = false;
  
  // Mock User Data (In real app, fetch from Riverpod provider)
  final int _userTrustScore = 85; 

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Book a Ride'),
        actions: [
            // Trust Score Display
            Center(
                child: Padding(
                    padding: const EdgeInsets.only(right: 16.0),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                            const Text("Trust Score", style: TextStyle(fontSize: 10)),
                            Text(_userTrustScore.toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                    ),
                ),
            )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pickup Dropdown
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Pickup Location', border: OutlineInputBorder()),
              initialValue: _pickup,
              items: mockStops.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (val) => setState(() => _pickup = val),
            ),
            const SizedBox(height: 16),
            
            // Drop Dropdown
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Drop Location', border: OutlineInputBorder()),
              initialValue: _drop,
              items: mockStops.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (val) => setState(() => _drop = val),
            ),
            const SizedBox(height: 24),

            // Priority Selector
            PrioritySelector(
              currentTrustScore: _userTrustScore,
              hasLuggage: _hasLuggage,
              onPriorityChanged: (val) => setState(() => _priority = val),
              onLuggageChanged: (val) => setState(() => _hasLuggage = val),
            ),
            
            const SizedBox(height: 32),
            
            // Book Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: (_pickup == null || _drop == null) 
                    ? null 
                    : () {
                        // Implement booking logic here
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Requesting ride... Priority: $_priority, Luggage: $_hasLuggage'))
                        );
                    },
                child: const Text('FIND RIDE'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
