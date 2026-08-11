// Friend Picker — searchable friend list with checkboxes

import 'package:flutter/material.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../../friends/repository/friends_repository.dart';

class FriendPicker extends StatefulWidget {
  final List<FriendListItem> friends;
  final Set<String> selectedIds;
  final ValueChanged<Set<String>> onSelectionChanged;

  const FriendPicker({
    super.key,
    required this.friends,
    required this.selectedIds,
    required this.onSelectionChanged,
  });

  @override
  State<FriendPicker> createState() => _FriendPickerState();
}

class _FriendPickerState extends State<FriendPicker> {
  final _searchController = TextEditingController();
  String _filter = '';
  late Set<String> _selectedIds;

  @override
  void initState() {
    super.initState();
    _selectedIds = Set.from(widget.selectedIds);
    _searchController.addListener(() {
      setState(() => _filter = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<FriendListItem> get _filteredFriends {
    if (_filter.isEmpty) return widget.friends;
    return widget.friends
        .where((f) => f.friendUsername.toLowerCase().contains(_filter))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search
        Container(
          decoration: BoxDecoration(
            color: VeilColors.surfaceElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: VeilColors.surfaceBorder, width: 0.5),
          ),
          child: TextField(
            controller: _searchController,
            style: VeilTypography.bodySmall.copyWith(color: VeilColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Search friends...',
              hintStyle: VeilTypography.bodySmall.copyWith(color: VeilColors.textMuted),
              prefixIcon: const Icon(Icons.search, color: VeilColors.textMuted, size: 18),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Selection count
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            '${_selectedIds.length} selected',
            style: VeilTypography.labelSmall.copyWith(
              color: VeilColors.textMuted,
              fontSize: 11,
            ),
          ),
        ),
        const SizedBox(height: 4),

        // Friend list
        Expanded(
          child: _filteredFriends.isEmpty
              ? Center(
                  child: Text(
                    _filter.isEmpty ? 'No friends yet' : 'No matches',
                    style: VeilTypography.bodySmall.copyWith(color: VeilColors.textMuted),
                  ),
                )
              : ListView.builder(
                  itemCount: _filteredFriends.length,
                  itemBuilder: (context, index) {
                    final friend = _filteredFriends[index];
                    final isSelected = _selectedIds.contains(friend.friendId);

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: VeilColors.purpleGradient,
                        ),
                        child: Center(
                          child: Text(
                            friend.friendUsername.isNotEmpty
                                ? friend.friendUsername[0].toUpperCase()
                                : '?',
                            style: VeilTypography.labelMedium.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      title: Text(
                        friend.friendUsername,
                        style: VeilTypography.bodySmall.copyWith(
                          color: VeilColors.textPrimary,
                        ),
                      ),
                      trailing: Checkbox(
                        value: isSelected,
                        onChanged: (_) => _toggleFriend(friend.friendId),
                        activeColor: VeilColors.purple,
                        checkColor: Colors.white,
                        side: const BorderSide(color: VeilColors.textMuted, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      onTap: () => _toggleFriend(friend.friendId),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _toggleFriend(String friendId) {
    setState(() {
      if (_selectedIds.contains(friendId)) {
        _selectedIds.remove(friendId);
      } else {
        _selectedIds.add(friendId);
      }
    });
    widget.onSelectionChanged(_selectedIds);
  }
}
