// Word Counter Field — caption input with live word count

import 'package:flutter/material.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class WordCounterField extends StatefulWidget {
  final int maxWords;
  final TextEditingController controller;
  final String hintText;

  const WordCounterField({
    super.key,
    required this.maxWords,
    required this.controller,
    this.hintText = 'Write a caption...',
  });

  @override
  State<WordCounterField> createState() => _WordCounterFieldState();
}

class _WordCounterFieldState extends State<WordCounterField> {
  int _wordCount = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_updateCount);
  }

  void _updateCount() {
    final text = widget.controller.text.trim();
    final count = text.isEmpty ? 0 : text.split(RegExp(r'\s+')).length;
    if (count != _wordCount) {
      setState(() => _wordCount = count);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOverLimit = _wordCount > widget.maxWords;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: VeilColors.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isOverLimit ? VeilColors.danger : VeilColors.surfaceBorder,
              width: isOverLimit ? 1.5 : 0.5,
            ),
          ),
          child: TextField(
            controller: widget.controller,
            maxLines: 3,
            minLines: 2,
            style: VeilTypography.bodyMedium.copyWith(
              color: VeilColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: VeilTypography.bodyMedium.copyWith(
                color: VeilColors.textMuted,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(14),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isOverLimit ? VeilColors.dangerFaint : VeilColors.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$_wordCount/${widget.maxWords} words',
                style: VeilTypography.labelSmall.copyWith(
                  color: isOverLimit ? VeilColors.danger : VeilColors.textMuted,
                  fontWeight: FontWeight.w500,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
        if (isOverLimit) ...[
          const SizedBox(height: 4),
          Text(
            'Caption exceeds ${widget.maxWords} words',
            style: VeilTypography.labelSmall.copyWith(
              color: VeilColors.danger,
              fontSize: 11,
            ),
          ),
        ],
      ],
    );
  }
}

/// Returns true if the current word count is within the allowed limit.
bool isWordCountWithinLimit(TextEditingController controller, int maxWords) {
  final text = controller.text.trim();
  if (text.isEmpty) return true;
  return text.split(RegExp(r'\s+')).length <= maxWords;
}
