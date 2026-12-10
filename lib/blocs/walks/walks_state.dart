import 'package:equatable/equatable.dart';

// Life of one walk:
// booked -> reported (volunteer sent a geotagged photo, LW13)
//        -> confirmed by staff (Paw Points are awarded) or rejected
// A rejected walk can be reported again with a new photo.
enum WalkStatus { booked, reported, confirmed, rejected }

extension WalkStatusText on WalkStatus {
  String get label => switch (this) {
    WalkStatus.booked => 'Booked',
    WalkStatus.reported => 'Waiting for staff',
    WalkStatus.confirmed => 'Confirmed',
    WalkStatus.rejected => 'Rejected · send a new photo',
  };
}

class WalkBooking extends Equatable {
  final String id;
  final String dogName;
  final String slot;
  final DateTime date;
  final WalkStatus status;

  const WalkBooking({
    required this.id,
    required this.dogName,
    required this.slot,
    required this.date,
    this.status = WalkStatus.booked,
  });

  bool isOn(DateTime day) =>
      date.year == day.year && date.month == day.month && date.day == day.day;

  bool get isToday => isOn(DateTime.now());

  // The volunteer can (re)send a photo report
  bool get canReport =>
      status == WalkStatus.booked || status == WalkStatus.rejected;

  bool get canCancel => status == WalkStatus.booked;

  WalkBooking copyWith({WalkStatus? status}) => WalkBooking(
    id: id,
    dogName: dogName,
    slot: slot,
    date: date,
    status: status ?? this.status,
  );

  // ---- Local storage (JSON) ----

  Map<String, dynamic> toJson() => {
    'id': id,
    'dogName': dogName,
    'slot': slot,
    'date': date.toIso8601String(),
    'status': status.name,
  };

  factory WalkBooking.fromJson(Map<String, dynamic> json) => WalkBooking(
    id: json['id'] as String,
    dogName: json['dogName'] as String,
    slot: json['slot'] as String,
    date: DateTime.parse(json['date'] as String),
    status: WalkStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => WalkStatus.booked,
    ),
  );

  @override
  List<Object?> get props => [id, dogName, slot, date, status];
}

// Immutable state of all bookings.
class WalksState extends Equatable {
  final List<WalkBooking> bookings;

  // One-time error message for the UI (shown in a SnackBar by BlocListener).
  final String? error;

  const WalksState({this.bookings = const [], this.error});

  // Latest booking of this dog, any status (also finished ones).
  WalkBooking? bookingFor(String dogName) {
    for (final b in bookings.reversed) {
      if (b.dogName == dogName) return b;
    }
    return null;
  }

  // Rule: a dog has at most ONE active booking.
  // A walk confirmed by staff is finished history and does not block.
  WalkBooking? activeFor(String dogName) {
    for (final b in bookings) {
      if (b.dogName == dogName && b.status != WalkStatus.confirmed) return b;
    }
    return null;
  }

  // Rule "one dog per day": there can be only one walk on each day.
  WalkBooking? walkOn(DateTime day) {
    for (final b in bookings) {
      if (b.isOn(day)) return b;
    }
    return null;
  }

  WalkBooking? get todayWalk => walkOn(DateTime.now());

  // The closest walk from today on that is not finished yet (for the Feed).
  WalkBooking? get nextWalk {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final upcoming =
        bookings
            .where(
              (b) =>
                  !b.date.isBefore(today) && b.status != WalkStatus.confirmed,
            )
            .toList()
          ..sort((a, b) {
            final byDay = a.date.compareTo(b.date);
            return byDay != 0 ? byDay : a.slot.compareTo(b.slot);
          });
    return upcoming.isEmpty ? null : upcoming.first;
  }

  List<WalkBooking> withStatus(WalkStatus status) =>
      bookings.where((b) => b.status == status).toList();

  @override
  List<Object?> get props => [bookings, error];
}
