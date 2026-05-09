// Veil Friends BLoC

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import '../repository/friends_repository.dart';

// ─── Events ────────────────────────────────────────────────────────────────────

abstract class FriendsEvent extends Equatable {
  const FriendsEvent();
  @override List<Object?> get props => [];
}

class FriendsLoadRequested extends FriendsEvent { const FriendsLoadRequested(); }
class FriendsSearchRequested extends FriendsEvent {
  final String query;
  const FriendsSearchRequested(this.query);
  @override List<Object?> get props => [query];
}
class FriendRequestSent extends FriendsEvent {
  final String targetUsername;
  const FriendRequestSent(this.targetUsername);
  @override List<Object?> get props => [targetUsername];
}
class FriendRequestAccepted extends FriendsEvent {
  final String requestId;
  const FriendRequestAccepted(this.requestId);
  @override List<Object?> get props => [requestId];
}

class FriendDeleted extends FriendsEvent {
  final String pairId;
  final String friendId;
  const FriendDeleted({required this.pairId, required this.friendId});
  @override List<Object?> get props => [pairId, friendId];
}

// ─── States ────────────────────────────────────────────────────────────────────

abstract class FriendsState extends Equatable {
  const FriendsState();
  @override List<Object?> get props => [];
}

class FriendsInitial extends FriendsState { const FriendsInitial(); }

class FriendsLoading extends FriendsState { const FriendsLoading(); }

class FriendsLoaded extends FriendsState {
  final List<FriendListItem> friends;
  final List<PendingRequest> pendingRequests;
  const FriendsLoaded({required this.friends, required this.pendingRequests});
  @override List<Object?> get props => [friends, pendingRequests];
}

class FriendsSearchResults extends FriendsState {
  final List<FriendSearchResult> results;
  final bool isLoading;
  const FriendsSearchResults({required this.results, this.isLoading = false});
  @override List<Object?> get props => [results, isLoading];
}

class FriendsError extends FriendsState {
  final String message;
  const FriendsError(this.message);
  @override List<Object?> get props => [message];
}

class FriendRequestSentState extends FriendsState {
  final String targetUsername;
  const FriendRequestSentState(this.targetUsername);
  @override List<Object?> get props => [targetUsername];
}

// ─── BLoC ────────────────────────────────────────────────────────────────────

class FriendsBloc extends Bloc<FriendsEvent, FriendsState> {
  final FriendsRepository _repo;

  FriendsBloc({required FriendsRepository repo})
      : _repo = repo,
        super(const FriendsInitial()) {
    on<FriendsLoadRequested>(_onLoad);
    on<FriendsSearchRequested>(_onSearch);
    on<FriendRequestSent>(_onRequestSent);
    on<FriendRequestAccepted>(_onRequestAccepted);
    on<FriendDeleted>(_onDeleted);
  }

  Future<void> _onDeleted(FriendDeleted event, Emitter<FriendsState> emit) async {
    // Optimistic UI: remove from current state immediately.
    if (state is FriendsLoaded) {
      final s = state as FriendsLoaded;
      emit(FriendsLoaded(
        friends: s.friends.where((f) => f.pairId != event.pairId).toList(),
        pendingRequests: s.pendingRequests,
      ));
    }
    try {
      await _repo.deleteFriend(event.pairId);
      // Refresh from server to confirm and pick up any RLS-rejected delete.
      add(const FriendsLoadRequested());
    } on PostgrestException catch (e) {
      emit(FriendsError(_extractSupabaseError(e)));
      add(const FriendsLoadRequested()); // restore real state
    } catch (e) {
      emit(FriendsError(_extractGenericError(e)));
      add(const FriendsLoadRequested());
    }
  }

  Future<void> _onLoad(FriendsLoadRequested event, Emitter<FriendsState> emit) async {
    emit(const FriendsLoading());
    try {
      final friends  = await _repo.listFriends();
      final pending  = await _repo.listPendingRequests();
      emit(FriendsLoaded(friends: friends, pendingRequests: pending));
    } on PostgrestException catch (e) {
      emit(FriendsError(_extractSupabaseError(e)));
    } on DioException catch (e) {
      emit(FriendsError(_extractError(e)));
    } catch (e) {
      emit(FriendsError(_extractGenericError(e)));
    }
  }

  Future<void> _onSearch(FriendsSearchRequested event, Emitter<FriendsState> emit) async {
    if (event.query.length < 2) {
      emit(const FriendsSearchResults(results: []));
      return;
    }
    emit(const FriendsSearchResults(results: [], isLoading: true));
    try {
      final results = await _repo.searchUsers(event.query);
      emit(FriendsSearchResults(results: results));
    } catch (_) {
      emit(const FriendsSearchResults(results: []));
    }
  }

  Future<void> _onRequestSent(FriendRequestSent event, Emitter<FriendsState> emit) async {
    try {
      await _repo.sendFriendRequest(event.targetUsername);
      emit(FriendRequestSentState(event.targetUsername));
    } on PostgrestException catch (e) {
      emit(FriendsError(_extractSupabaseError(e)));
    } on DioException catch (e) {
      emit(FriendsError(_extractError(e)));
    } catch (e) {
      emit(FriendsError(_extractGenericError(e)));
    }
  }

  Future<void> _onRequestAccepted(FriendRequestAccepted event, Emitter<FriendsState> emit) async {
    try {
      await _repo.acceptFriendRequest(event.requestId);
      add(const FriendsLoadRequested());
    } on PostgrestException catch (e) {
      emit(FriendsError(_extractSupabaseError(e)));
    } on DioException catch (e) {
      emit(FriendsError(_extractError(e)));
    }
  }

  String _extractError(DioException e) {
    try {
      final data = e.response?.data;
      if (data is Map && data['error'] != null) return data['error'] as String;
    } catch (_) {}
    return 'Network error';
  }

  String _extractSupabaseError(PostgrestException e) {
    final message = e.message.toLowerCase();

    if (message.contains('violates row-level security')) {
      return 'Permission denied. Check Supabase RLS policies for this action.';
    }

    if (message.contains('duplicate key')) {
      return 'This request already exists.';
    }

    return 'Unable to load connections right now. Please try again.';
  }

  String _extractGenericError(Object e) {
    final message = e.toString();
    if (message.startsWith('Exception: ')) {
      return message.substring('Exception: '.length);
    }
    return message;
  }
}
