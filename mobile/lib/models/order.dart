class OrderTicket {
  final int id;
  final String row;
  final int number;
  final String type; // STANDARD | VIP | ACCESSIBLE
  final int priceCop;
  final String status;
  final String? qrCode;

  OrderTicket({
    required this.id,
    required this.row,
    required this.number,
    required this.type,
    required this.priceCop,
    required this.status,
    required this.qrCode,
  });

  String get label => '$row$number';

  String get typeLabel => switch (type) {
        'VIP' => 'VIP',
        'ACCESSIBLE' => 'Accesible',
        _ => 'Estándar',
      };

  factory OrderTicket.fromJson(Map<String, dynamic> json) => OrderTicket(
        id: json['id'] as int,
        row: json['row'] as String,
        number: json['number'] as int,
        type: json['type'] as String,
        priceCop: json['priceCop'] as int,
        status: json['status'] as String,
        qrCode: json['qrCode'] as String?,
      );
}

class Order {
  final int id;
  final String status;
  final int totalCop;
  final DateTime expiresAt;
  final DateTime createdAt;
  final String? movieTitle;
  final String? posterUrl;
  final String? theaterName;
  final DateTime? startsAt;
  final List<OrderTicket> tickets;
  final String? paymentMethod;
  final String? paymentReference;

  Order({
    required this.id,
    required this.status,
    required this.totalCop,
    required this.expiresAt,
    required this.createdAt,
    required this.movieTitle,
    required this.posterUrl,
    required this.theaterName,
    required this.startsAt,
    required this.tickets,
    required this.paymentMethod,
    required this.paymentReference,
  });

  String get seatsLabel => tickets.map((t) => t.label).join(', ');

  factory Order.fromJson(Map<String, dynamic> json) {
    final showtime = json['showtime'] as Map<String, dynamic>?;
    final payment = json['payment'] as Map<String, dynamic>?;

    return Order(
      id: json['id'] as int,
      status: json['status'] as String,
      totalCop: json['totalCop'] as int,
      expiresAt: DateTime.parse(json['expiresAt'] as String).toLocal(),
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      movieTitle: showtime?['movieTitle'] as String?,
      posterUrl: showtime?['posterUrl'] as String?,
      theaterName: showtime?['theaterName'] as String?,
      startsAt: showtime == null
          ? null
          : DateTime.parse(showtime['startsAt'] as String).toLocal(),
      tickets: (json['tickets'] as List)
          .map((t) => OrderTicket.fromJson(t as Map<String, dynamic>))
          .toList(),
      paymentMethod: payment?['method'] as String?,
      paymentReference: payment?['reference'] as String?,
    );
  }
}
