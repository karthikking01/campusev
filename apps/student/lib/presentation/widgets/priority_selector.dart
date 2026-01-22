import 'package:flutter/material.dart';

class PrioritySelector extends StatefulWidget {
  final int currentTrustScore;
  final ValueChanged<String> onPriorityChanged;
  final bool hasLuggage;
  final ValueChanged<bool> onLuggageChanged;

  const PrioritySelector({
    super.key,
    required this.currentTrustScore,
    required this.onPriorityChanged,
    required this.hasLuggage,
    required this.onLuggageChanged,
  });

  @override
  State<PrioritySelector> createState() => _PrioritySelectorState();
}

class _PrioritySelectorState extends State<PrioritySelector> {
  String _selectedPriority = 'standard'; // standard, medical

  void _handlePriorityChange(String? value) {
    if (value == null) return;

    if (value == 'medical') {
      if (widget.currentTrustScore < 60) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Trust score too low for Medical priority.')),
        );
        return;
      }

      // Warning Modal
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirm Medical Priority'),
          content: const Text(
            'Use this ONLY for genuine medical needs.\n\n'
            'Misuse will result in a penalty (-20 Trust Score).\n'
            'Repeated misuse checks are in place.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                setState(() {
                  _selectedPriority = value;
                });
                widget.onPriorityChanged(value);
                Navigator.pop(context);
              },
              child: const Text('Confirm'),
            ),
          ],
        ),
      );
    } else {
      setState(() {
        _selectedPriority = value;
      });
      widget.onPriorityChanged(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Priority Type', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            RadioListTile<String>(
              title: const Text('Standard Ride'),
              value: 'standard',
              groupValue: _selectedPriority,
              onChanged: _handlePriorityChange,
            ),
            RadioListTile<String>(
              title: const Text('Medical / Emergency'),
              subtitle: const Text('+50 Priority Score'),
              value: 'medical',
              groupValue: _selectedPriority,
              onChanged: _handlePriorityChange,
              secondary: const Icon(Icons.local_hospital, color: Colors.red),
            ),
            const Divider(),
            SwitchListTile(
              title: const Text('I have Luggage'),
              subtitle: const Text('+20 Priority Score, occupies 1.5 seats'),
              value: widget.hasLuggage,
              onChanged: (val) {
                widget.onLuggageChanged(val);
              },
            ),
          ],
        ),
      ),
    );
  }
}
