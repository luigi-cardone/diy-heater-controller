import 'package:flutter/material.dart';
import '../buttons/primary_button.dart';
import '../buttons/secondary_button.dart';

class CardActionBar extends StatelessWidget {
  final VoidCallback onCancel;
  final VoidCallback onDone;
  const CardActionBar({super.key, required this.onCancel, required this.onDone});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SecondaryButton(label: 'Cancel', onPressed: onCancel),
        PrimaryButton(label: 'Done', onPressed: onDone, expanded: false),
      ],
    );
  }
}
