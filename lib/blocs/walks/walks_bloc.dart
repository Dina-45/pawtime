import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pawtime/blocs/walks/walks_event.dart';
import 'package:pawtime/blocs/walks/walks_state.dart';
import 'package:pawtime/services/storage_service.dart';
import 'package:pawtime/utils/formatters.dart';

// All walk rules live here, not in the widgets.
// Bookings are saved to disk, so they survive an app restart.
class WalksBloc extends Bloc<WalksEvent, WalksState> {
  WalksBloc({StorageService? storage})
    : _storage = storage,
      super(
        WalksState(
          bookings:
              storage?.loadList(
                StorageService.walksKey,
                WalkBooking.fromJson,
              ) ??
              const [],
        ),
      ) {
    on<BookWalkEvent>(_onBook);
    on<CancelWalkEvent>(_onCancel);
    on<ReportWalkEvent>(_onReport);
    on<ConfirmWalkEvent>(_onConfirm);
    on<RejectWalkEvent>(_onReject);
  }

  final StorageService? _storage;

  // Called after every emit -> bookings are written to disk.
  @override
  void onChange(Change<WalksState> change) {
    super.onChange(change);
    _storage?.saveList(
      StorageService.walksKey,
      change.nextState.bookings.map((b) => b.toJson()).toList(),
    );
  }

  void _onBook(BookWalkEvent event, Emitter<WalksState> emit) {
    // Rule: one active booking per dog (until staff confirms the walk)
    if (state.activeFor(event.dogName) != null) {
      _fail(emit, '${event.dogName} is already booked.');
      return;
    }

    // Rule: one dog per day
    final now = DateTime.now();
    final picked = event.date ?? now;
    final day = DateTime(picked.year, picked.month, picked.day);
    final sameDay = state.walkOn(day);
    if (sameDay != null) {
      _fail(
        emit,
        'One dog per day: you already walk ${sameDay.dogName} '
        '${formatDay(day)} at ${sameDay.slot}.',
      );
      return;
    }

    final booking = WalkBooking(
      id: '${event.dogName}_${now.millisecondsSinceEpoch}',
      dogName: event.dogName,
      slot: event.slot,
      date: day,
    );
    // New list, the old one is not changed
    emit(WalksState(bookings: [...state.bookings, booking]));
  }

  void _onCancel(CancelWalkEvent event, Emitter<WalksState> emit) {
    final booking = state.activeFor(event.dogName);
    if (booking == null) return;
    if (!booking.canCancel) {
      _fail(emit, 'This walk is already reported and cannot be cancelled.');
      return;
    }
    emit(
      WalksState(
        bookings: state.bookings
            .where((b) => b.dogName != event.dogName)
            .toList(),
      ),
    );
  }

  void _onReport(ReportWalkEvent event, Emitter<WalksState> emit) {
    final booking = state.activeFor(event.dogName);
    if (booking == null || !booking.canReport) return;
    _setStatus(emit, booking.id, WalkStatus.reported);
  }

  // Staff: only a reported walk can be confirmed or rejected
  void _onConfirm(ConfirmWalkEvent event, Emitter<WalksState> emit) {
    if (_statusOf(event.walkId) != WalkStatus.reported) return;
    _setStatus(emit, event.walkId, WalkStatus.confirmed);
  }

  void _onReject(RejectWalkEvent event, Emitter<WalksState> emit) {
    if (_statusOf(event.walkId) != WalkStatus.reported) return;
    _setStatus(emit, event.walkId, WalkStatus.rejected);
  }

  WalkStatus? _statusOf(String walkId) {
    for (final b in state.bookings) {
      if (b.id == walkId) return b.status;
    }
    return null;
  }

  void _setStatus(Emitter<WalksState> emit, String walkId, WalkStatus status) {
    emit(
      WalksState(
        bookings: state.bookings
            .map((b) => b.id == walkId ? b.copyWith(status: status) : b)
            .toList(),
      ),
    );
  }

  // Emit the error once, then clear it, so the same error can appear again.
  void _fail(Emitter<WalksState> emit, String message) {
    emit(WalksState(bookings: state.bookings, error: message));
    emit(WalksState(bookings: state.bookings));
  }
}
