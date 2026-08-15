// HERE Editor Screen — Retro aesthetic
// Cream background, Courier toolbar labels, brown slider track,
// filter thumbnails with Polaroid frame borders.

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/here_editor_bloc.dart';
import '../bloc/here_editor_event.dart';
import '../bloc/here_editor_state.dart';
import '../theme/retro_theme.dart';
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
        if (state.isSaved) widget.onNext(state.editedBytes);
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: RetroColors.paperDeep,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: RetroColors.paperDeep,
        border: Border(
          bottom: BorderSide(color: RetroColors.paperBorder, width: 0.8),
        ),
      ),
      child: Row(
        children: [
          // Back — stamp style
          GestureDetector(
            onTap: widget.onBack,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: RetroColors.polaroidWhite,
                border: Border.all(color: RetroColors.ink, width: 1.5),
                borderRadius: BorderRadius.circular(3),
                boxShadow: [
                  BoxShadow(
                    color: RetroColors.ink.withValues(alpha: 0.15),
                    offset: const Offset(2, 2),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: RetroColors.ink, size: 16),
            ),
          ),
          const Spacer(),
          if (state.hasEdits)
            GestureDetector(
              onTap: () =>
                  context.read<HereEditorBloc>().add(const EditorReset()),
              child: Text('RESET', style: RetroType.stampLabel),
            ),
          const SizedBox(width: 16),
          // Next — dark ink button
          GestureDetector(
            onTap: state.isProcessing
                ? null
                : () =>
                    context.read<HereEditorBloc>().add(const EditorSave()),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
              decoration: BoxDecoration(
                color:
                    state.isProcessing ? RetroColors.inkMuted : RetroColors.ink,
                borderRadius: BorderRadius.circular(3),
                boxShadow: [
                  BoxShadow(
                    color: RetroColors.ink.withValues(alpha: 0.3),
                    offset: const Offset(2, 3),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: state.isProcessing
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                          color: RetroColors.inkWhite, strokeWidth: 2),
                    )
                  : Text('NEXT →',
                      style: RetroType.stampLabel
                          .copyWith(color: RetroColors.inkWhite)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview(HereEditorState state) {
    if (state.editedBytes.isEmpty) {
      return Center(
        child: CircularProgressIndicator(
            color: RetroColors.filmBrown, strokeWidth: 2),
      );
    }

    return Container(
      color: RetroColors.paperDeep,
      child: Stack(
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: RetroColors.polaroidWhite,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(3, 5),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 36),
              child: ClipRect(
                child: Image.memory(
                  Uint8List.fromList(state.editedBytes),
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                ),
              ),
            ),
          ),
          if (_showCropOverlay)
            Positioned.fill(
              child: CropOverlay(
                imageSize: Size.zero,
                initialCrop: state.cropRect,
                onCropChanged: (rect) {
                  context
                      .read<HereEditorBloc>()
                      .add(EditorCropApplied(rect));
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildToolBar() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        color: RetroColors.paper,
        border: Border(
          top: BorderSide(color: RetroColors.paperBorder, width: 0.8),
          bottom: BorderSide(color: RetroColors.paperBorder, width: 0.5),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _toolTab(Icons.auto_awesome_outlined, 'FILTERS', _EditorTool.filters),
          _toolTab(Icons.crop_outlined, 'CROP', _EditorTool.crop),
          _toolTab(Icons.tune_outlined, 'ADJUST', _EditorTool.adjust),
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
              color: isActive ? RetroColors.ink : RetroColors.inkMuted,
              size: 20),
          const SizedBox(height: 3),
          Text(
            label,
            style: RetroType.filterLabel.copyWith(
              color: isActive ? RetroColors.ink : RetroColors.inkMuted,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.normal,
            ),
          ),
          if (isActive)
            Container(
              margin: const EdgeInsets.only(top: 3),
              height: 2,
              width: 24,
              color: RetroColors.filmRed,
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
      height: 120,
      color: RetroColors.paper,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: HereFilterType.values.length,
        itemBuilder: (context, index) {
          final filter = HereFilterType.values[index];
          final isSelected = state.currentFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: GestureDetector(
              onTap: () => context
                  .read<HereEditorBloc>()
                  .add(EditorFilterApplied(filter)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: RetroColors.polaroidWhite,
                      border: Border.all(
                        color: isSelected
                            ? RetroColors.ink
                            : RetroColors.paperBorder,
                        width: isSelected ? 2 : 1,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: RetroColors.ink.withValues(alpha: 0.2),
                                offset: const Offset(2, 2),
                                blurRadius: 0,
                              )
                            ]
                          : null,
                    ),
                    padding: const EdgeInsets.all(4),
                    child: FilterThumbnail(
                      filter: filter,
                      previewBytes: Uint8List.fromList(
                        state.editedBytes.isEmpty
                            ? state.originalBytes
                            : state.editedBytes,
                      ),
                      isSelected: isSelected,
                      onTap: () => context
                          .read<HereEditorBloc>()
                          .add(EditorFilterApplied(filter)),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    filter.name.toUpperCase(),
                    style: RetroType.filterLabel.copyWith(
                      color: isSelected
                          ? RetroColors.ink
                          : RetroColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).animate().fadeIn(duration: 200.ms);
  }

  Widget _buildCropTools(HereEditorState state) {
    return Container(
      height: 72,
      color: RetroColors.paper,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _cropAction(Icons.rotate_90_degrees_ccw_outlined, 'ROTATE', () {
            context.read<HereEditorBloc>().add(const EditorRotated());
          }),
          _cropAction(Icons.crop_square_outlined, 'RESET CROP', () {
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
          Icon(icon, color: RetroColors.inkFaint, size: 24),
          const SizedBox(height: 4),
          Text(label, style: RetroType.filterLabel),
        ],
      ),
    );
  }

  Widget _buildAdjustTools(HereEditorState state) {
    return Container(
      height: 124,
      color: RetroColors.paper,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        children: [
          _retroSlider(
            icon: Icons.brightness_6_outlined,
            label: 'BRIGHT',
            value: state.brightness,
            onChanged: (v) => context
                .read<HereEditorBloc>()
                .add(EditorBrightnessChanged(v)),
          ),
          const SizedBox(height: 10),
          _retroSlider(
            icon: Icons.contrast_outlined,
            label: 'CONTRAST',
            value: state.contrast,
            onChanged: (v) => context
                .read<HereEditorBloc>()
                .add(EditorContrastChanged(v)),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 200.ms);
  }

  Widget _retroSlider({
    required IconData icon,
    required String label,
    required double value,
    required ValueChanged<double> onChanged,
  }) {
    return Row(
      children: [
        Icon(icon, color: RetroColors.inkFaint, size: 18),
        const SizedBox(width: 6),
        SizedBox(
          width: 60,
          child: Text(label, style: RetroType.filterLabel),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderThemeData(
              trackHeight: 2,
              activeTrackColor: RetroColors.filmBrown,
              inactiveTrackColor: RetroColors.paperBorder,
              thumbColor: RetroColors.ink,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayColor: RetroColors.filmBrown.withValues(alpha: 0.15),
            ),
            child: Slider(value: value, min: -1.0, max: 1.0, onChanged: onChanged),
          ),
        ),
        SizedBox(
          width: 30,
          child: Text(
            '${(value * 100).round()}',
            style: RetroType.timestamp.copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
