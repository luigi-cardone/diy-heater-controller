import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';

class PinInputRow extends StatefulWidget {
  final String title;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool hasError;
  final String? errorText;
  final bool obscureText;
  final ValueChanged<String>? onChanged;

  const PinInputRow({
    super.key,
    required this.title,
    required this.controller,
    this.focusNode,
    this.hasError = false,
    this.errorText,
    this.obscureText = true,
    this.onChanged,
  });

  @override
  State<PinInputRow> createState() => _PinInputRowState();
}

class _PinInputRowState extends State<PinInputRow> {
  // If the caller didn't provide a FocusNode, we own and manage one
  // ourselves so we can still listen for focus changes.
  late final FocusNode _focusNode;
  late final bool _ownsFocusNode;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _ownsFocusNode = widget.focusNode == null;
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    setState(() => _isFocused = _focusNode.hasFocus);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    if (_ownsFocusNode) _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.controller.text;
    final boxBorderColor = widget.hasError
        ? AppColors.red
        : (_isFocused ? AppColors.black : AppColors.grey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.errorText == null ? widget.title : "${widget.title} - ${widget.errorText}",
          style: AppTextStyles.smallBold.copyWith(
            color: widget.hasError ? AppColors.red : AppColors.black,
          ),
        ),
        const SizedBox(height: 10),
        Stack(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(
                6,
                (index) {
                  final hasDigit = index < value.length;
                  return Container(
                    width: 45,
                    height: 50,
                    decoration: BoxDecoration(
                      // Grey fill while focused (and no error), like the
                      // border color, but only when this box already has
                      // a digit — matches typical PIN UI conventions
                      // where the empty/active box outline changes, not
                      // necessarily every box's fill. Adjust below if you
                      // want the fill itself to go grey instead.
                      color: AppColors.white,
                      border: Border.all(color: boxBorderColor, width: 4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: hasDigit
                        ? Text(
                            widget.obscureText ? '•' : value[index],
                            style: AppTextStyles.bigMedium,
                          )
                        : const SizedBox.shrink(),
                  );
                },
              ),
            ),
            Positioned.fill(
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                obscureText: false,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  counterText: '',
                  contentPadding: EdgeInsets.zero,
                ),
                style: const TextStyle(color: Colors.transparent, height: 0.01),
                cursorColor: Colors.transparent,
                onChanged: widget.onChanged,
              ),
            ),
          ],
        ),
      ],
    );
  }
}