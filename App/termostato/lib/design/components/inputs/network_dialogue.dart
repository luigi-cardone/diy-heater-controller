import 'dart:async';

import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';
class WifiSelectionDialog extends StatefulWidget {
  final List<String> choices;
  final String title;
  final Future<List<String>> Function() onRefresh;

  const WifiSelectionDialog({
    super.key,
    required this.choices,
    required this.title,
    required this.onRefresh,
  });

  @override
  State<WifiSelectionDialog> createState() => _WifiSelectionDialogState();
}

class _WifiSelectionDialogState extends State<WifiSelectionDialog> {
  late List<String> _choices;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _choices = widget.choices;
  }

  Future<void> _handleRefresh() async {
    setState(() => _refreshing = true);
    final fresh = await widget.onRefresh();
    if (!mounted) return;
    setState(() {
      _choices = fresh;
      _refreshing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.white,
      shape: Border.all(color: AppColors.black, width: 4),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(widget.title),
          IconButton(
            onPressed: _refreshing ? null : _handleRefresh,
            icon: _refreshing
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: _choices.length,
          itemBuilder: (context, index) => ListTile(
            title: Text(_choices[index]),
            onTap: () => Navigator.pop(context, _choices[index]),
          ),
        ),
      ),
    );
  }
}