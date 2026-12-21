class Seat {
  final int id;
  final String row;
  final int number;
  final String type; // STANDARD | VIP | ACCESSIBLE
  final bool taken;

  Seat({
    required this.id,
    required this.row,
    required this.number,
    required this.type,
    required this.taken,
  });

  factory Seat.fromJson(Map<String, dynamic> json) => Seat(
        id: json['id'] as int,
        row: json['row'] as String,
        number: json['number'] as int,
        type: json['type'] as String,
        taken: json['status'] == 'TAKEN',
      );
}

class ShowtimeSeats {
  final int id;
  final DateTime startsAt;
  final int basePriceCop;
  final String movieTitle;
  final String theaterName;
  final List<Seat> seats;

  ShowtimeSeats({
    required this.id,
    required this.startsAt,
    required this.basePriceCop,
    required this.movieTitle,
    required this.theaterName,
    required this.seats,
  });

  factory ShowtimeSeats.fromJson(Map<String, dynamic> json) => ShowtimeSeats(
        id: json['id'] as int,
        startsAt: DateTime.parse(json['startsAt'] as String).toLocal(),
        basePriceCop: json['basePriceCop'] as int,
        movieTitle: json['movie']['title'] as String,
        theaterName: json['theater']['name'] as String,
        seats: (json['seats'] as List)
            .map((s) => Seat.fromJson(s as Map<String, dynamic>))
            .toList(),
      );
}
