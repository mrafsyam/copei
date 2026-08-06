import 'package:flutter/material.dart';

/// Small inline spinner sized to sit inside a button in place of its label
/// while an async action is in flight.
class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 16,
      width: 16,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }
}
