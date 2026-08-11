// HERE Editor Screen — photo editing with filters, crop, rotate, brightness, contrast

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../bloc/here_editor_bloc.dart';
import '../bloc/here_editor_event.dart';
import '../bloc/here_editor_state.dart';
import '../widgets/filter_thumbnail.dart';
import '../widgets/crop_overlay.dart';

class HereEditorScreen extends StatefulWidget {
  final Uint8List photoBytes;
  final Function(List<int> editedBytes) onNext;
  final VoidCallback onBack;

  const HereEditorScreen({
    super.key,
    required this.photoBytes,
    required this.onNext,
    required this.onBack,
  });

  @override
  State<HereEditorScreen> createState() => _HereEditorScreenState();
}

enum _EditorTool { filters, crop, adjust }

class _HereEditorScreenState extends State<HereEditorScreen> {
  _EditorTool _activeTool = _EditorTool.filters;
  bool _showCropOverlay = false;

  @override
  void initState() {
    super.initState();
    context.read<HereEditorBloc>().add(EditorPhotoLoaded(widget.photoBytes));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<HereEditorBloc, HereEditorState>(
      listener: (context, state) {
        if (state.isSaved) {
          widget.onNext(state.editedBytes);
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Column(
              children: [
                _buildTopBar(state),
                Expanded(child: _buildPreview(state)),
                _buildToolBar(),
                _buildToolPanel(state),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(HereEditorState state) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: widget.onBack,
          ),
          const Spacer(),
          if (state.hasEdits)
            TextButton(
              onPressed: () =>
                  context.read<HereEditorBloc>().add(const EditorReset()),
              child: Text('Reset',
                  style: VeilTypography.labelMedium
                      .copyWith(color: VeilColors.textSecondary)),
            ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: state.isProcessing
                ? null
                : () => context.read<HereEditorBloc>().add(const EditorSave()),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                gradient: VeilColors.purpleGradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: state.isProcessing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : Text('Next',
                      style: VeilTypography.labelMedium
                          .copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview(HereEditorState state) {
    if (state.editedBytes.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: VeilColors.purple, strokeWidth: 2),
      );
    }

    return Stack(
      children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Image.memory(
              Uint8List.fromList(state.editedBytes),
              fit: BoxFit.contain,
              gaplessPlayback: true,
            ),
          ),
        ),
        if (_showCropOverlay)
          Positioned.fill(
            child: CropOverlay(
              imageSize: Size.zero, // layout-driven
              initialCrop: state.cropRect,
              onCropChanged: (rect) {
                context.read<HereEditorBloc>().add(EditorCropApplied(rect));
              },
            ),
          ),
      ],
    );
  }

  Widget _buildToolBar() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _toolTab(Icons.auto_awesome, 'Filters', _EditorTool.filters),
          _toolTab(Icons.crop, 'Crop', _EditorTool.crop),
          _toolTab(Icons.tune, 'Adjust', _EditorTool.adjust),
        ],
      ),
    );
  }

  Widget _toolTab(IconData icon, String label, _EditorTool tool) {
    final isActive = _activeTool == tool;
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeTool = tool;
          _showCropOverlay = tool == _EditorTool.crop;
        });
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              color: isActive ? VeilColors.purple : VeilColors.textSecondary,
              size: 22),
          const SizedBox(height: 4),
          Text(
            label,
            style: VeilTypography.labelSmall.copyWith(
              color: isActive ? VeilColors.purple : VeilColors.textSecondary,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolPanel(HereEditorState state) {
    switch (_activeTool) {
      case _EditorTool.filters:
        return _buildFilterStrip(state);
      case _EditorTool.crop:
        return _buildCropTools(state);
      case _EditorTool.adjust:
        return _buildAdjustTools(state);
    }
  }

  Widget _buildFilterStrip(HereEditorState state) {
    return Container(
      height: 110,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: HereFilterType.values.length,
        itemBuilder: (context, index) {
          final filter = HereFilterType.values[index];
          return FilterThumbnail(
            filter: filter,
            previewBytes: Uint8List.fromList(
              state.editedBytes.isEmpty
                  ? state.originalBytes
                  : state.editedBytes,
            ),
            isSelected: state.currentFilter == filter,
            onTap: () => context
                .read<HereEditorBloc>()
                .add(EditorFilterApplied(filter)),
          );
        },
      ),
    ).animate().fadeIn(duration: 200.ms);
  }

  Widget _buildCropTools(HereEditorState state) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _cropAction(Icons.rotate_90_degrees_ccw, 'Rotate', () {
            context.read<HereEditorBloc>().add(const EditorRotated());
          }),
          _cropAction(Icons.crop_square, 'Reset Crop', () {
            setState(() => _showCropOverlay = true);
          }),
        ],
      ),
    ).animate().fadeIn(duration: 200.ms);
  }

  Widget _cropAction(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: VeilColors.textSecondary, size: 24),
          const SizedBox(height: 4),
          Text(label,
              style: VeilTypography.labelSmall.copyWith(
                  color: VeilColors.textSecondary, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildAdjustTools(HereEditorState state) {
    return Container(
      height: 120,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        children: [
          _slider(
            icon: Icons.brightness_6,
            label: 'Brightness',
            value: state.brightness,
            onChanged: (v) => context
                .read<HereEditorBloc>()
                .add(EditorBrightnessChanged(v)),
          ),
          const SizedBox(height: 8),
          _slider(
            icon: Icons.contrast,
            label: 'Contrast',
            value: state.contrast,
            onChanged: (v) => context
                .read<HereEditorBloc>()
                .add(EditorContrastChanged(v)),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 200.ms);
  }

  Widget _slider({
    required IconData icon,
    required String label,
    required double value,
    required ValueChanged<double> onChanged,
  }) {
    return Row(
      children: [
        Icon(icon, color: VeilColors.textSecondary, size: 18),
        const SizedBox(width: 8),
        SizedBox(
          width: 56,
          child: Text(label,
              style: VeilTypography.labelSmall
                  .copyWith(color: VeilColors.textSecondary, fontSize: 10)),
        ),
        Expanded(
          child: SliderTheme(
            data: const SliderThemeData(
              trackHeight: 2,
              activeTrackColor: VeilColors.purple,
              inactiveTrackColor: VeilColors.surfaceBorder,
              thumbColor: VeilColors.purple,
              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayColor: VeilColors.purpleFaint,
            ),
            child: Slider(
              value: value,
              min: -1.0,
              max: 1.0,
              onChanged: onChanged,
            ),
          ),
        ),
        SizedBox(
          width: 30,
          child: Text(
            '${(value * 100).round()}',
            style: VeilTypography.labelSmall
                .copyWith(color: VeilColors.textMuted, fontSize: 10),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
