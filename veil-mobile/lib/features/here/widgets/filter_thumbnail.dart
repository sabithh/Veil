// Filter Thumbnail — small preview tile for the editor filter strip

import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../bloc/here_editor_event.dart';

class FilterThumbnail extends StatelessWidget {
  final HereFilterType filter;
  final Uint8List previewBytes;
  final bool isSelected;
  final VoidCallback onTap;

  const FilterThumbnail({
    super.key,
    required this.filter,
    required this.previewBytes,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected ? VeilColors.purple : VeilColors.surfaceBorder,
                  width: isSelected ? 2.5 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: previewBytes.isNotEmpty
                    ? Image.memory(
                        previewBytes,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                      )
                    : Container(color: VeilColors.surfaceElevated),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              filter.displayName,
              style: VeilTypography.labelSmall.copyWith(
                color: isSelected ? VeilColors.purple : VeilColors.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                fontSize: 10,
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
