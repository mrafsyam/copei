import 'package:flutter/material.dart';

import '../../core/outlet_info.dart';

class VisitUsScreen extends StatelessWidget {
  const VisitUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Visit Us')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(OutletInfo.name, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          const _InfoRow(icon: Icons.location_on, label: OutletInfo.address),
          const _InfoRow(icon: Icons.access_time, label: OutletInfo.hoursDisplay),
          const _InfoRow(icon: Icons.phone, label: OutletInfo.phone),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
        ],
      ),
    );
  }
}
