// Status Whisper Bar — Ephemeral 24-hour bio status note

import 'package:flutter/material.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import 'word_counter_field.dart';

class StatusWhisperBar extends StatelessWidget {
  final String statusWhisper;
  final DateTime? updatedAt;
  final bool isOwnProfile;
  final ValueChanged<String>? onStatusUpdated;

  const StatusWhisperBar({
    super.key,
    required this.statusWhisper,
    this.updatedAt,
    required this.isOwnProfile,
    this.onStatusUpdated,
  });

  bool get _isExpired {
    if (updatedAt == null) return true;
    final diff = DateTime.now().difference(updatedAt!);
    return diff.inHours >= 24;
  }

  int get _hoursLeft {
    if (updatedAt == null) return 0;
    final diff = DateTime.now().difference(updatedAt!);
    final remaining = 24 - diff.inHours;
    return remaining.clamp(0, 24);
  }

  @override
  Widget build(BuildContext context) {
    final activeText = _isExpired ? '' : statusWhisper.trim();

    if (activeText.isEmpty && !isOwnProfile) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: isOwnProfile ? () => _showEditDialog(context, activeText) : null,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: VeilColors.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: activeText.isNotEmpty
                ? VeilColors.purple.withValues(alpha: 0.4)
                : VeilColors.surfaceBorder,
            width: 0.8,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.graphic_eq_rounded,
              size: 16,
              color: activeText.isNotEmpty
                  ? VeilColors.purpleLight
                  : VeilColors.textMuted,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                activeText.isNotEmpty
                    ? '"$activeText"'
                    : 'Tap to add a 24-hour status whisper...',
                style: VeilTypography.bodySmall.copyWith(
                  color: activeText.isNotEmpty
                      ? VeilColors.textPrimary
                      : VeilColors.textMuted,
                  fontStyle: activeText.isNotEmpty
                      ? FontStyle.italic
                      : FontStyle.normal,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (activeText.isNotEmpty && _hoursLeft > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: VeilColors.purpleFaint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${_hoursLeft}h left',
                  style: VeilTypography.labelSmall.copyWith(
                    color: VeilColors.purpleLight,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ] else if (isOwnProfile) ...[
              const SizedBox(width: 8),
              const Icon(Icons.edit_outlined, size: 14, color: VeilColors.textMuted),
            ],
          ],
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context, String currentText) {
    final controller = TextEditingController(text: currentText);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VeilColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.graphic_eq_rounded, color: VeilColors.purple),
            const SizedBox(width: 8),
            Text('24h Status Whisper', style: VeilTypography.titleMedium),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Set a short thought or status that automatically expires after 24 hours.',
              style: VeilTypography.bodySmall.copyWith(color: VeilColors.textSecondary),
            ),
            const SizedBox(height: 14),
            WordCounterField(
              maxWords: 15,
              controller: controller,
              hintText: 'What is happening right now?...',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          if (currentText.isNotEmpty)
            TextButton(
              onPressed: () {
                onStatusUpdated?.call('');
                Navigator.of(ctx).pop();
              },
              style: TextButton.styleFrom(foregroundColor: VeilColors.danger),
              child: const Text('Clear'),
            ),
          TextButton(
            onPressed: () {
              if (isWordCountWithinLimit(controller, 15)) {
                onStatusUpdated?.call(controller.text.trim());
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Save', style: TextStyle(color: VeilColors.purple)),
          ),
        ],
      ),
    );
  }
}
