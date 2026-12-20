class Showtime {
  final int id;
  final DateTime startsAt;
  final int basePriceCop;
  final String theaterName;

  Showtime({
    required this.id,
    required this.startsAt,
    required this.basePriceCop,
    required this.theaterName,
  });

  factory Showtime.fromJson(Map<String, dynamic> json) => Showtime(
        id: json['id'] as int,
        // El backend manda UTC; lo pasamos a la hora local del dispositivo.
        startsAt: DateTime.parse(json['startsAt'] as String).toLocal(),
        basePriceCop: json['basePriceCop'] as int,
        theaterName: json['theater']['name'] as String,
      );
}

class Movie {
  final int id;
  final String title;
  final String synopsis;
  final int durationMin;
  final String rating;
  final String posterUrl;
  final bool featured;
  final List<String> genres;
  final List<Showtime> showtimes;

  Movie({
    required this.id,
    required this.title,
    required this.synopsis,
    required this.durationMin,
    required this.rating,
    required this.posterUrl,
    required this.featured,
    required this.genres,
    required this.showtimes,
  });

  factory Movie.fromJson(Map<String, dynamic> json) => Movie(
        id: json['id'] as int,
        title: json['title'] as String,
        synopsis: json['synopsis'] as String,
        durationMin: json['durationMin'] as int,
        rating: json['rating'] as String,
        posterUrl: json['posterUrl'] as String,
        featured: json['featured'] as bool,
        genres: (json['genres'] as List)
            .map((g) => g['name'] as String)
            .toList(),
        showtimes: (json['showtimes'] as List)
            .map((s) => Showtime.fromJson(s as Map<String, dynamic>))
            .toList(),
      );
}
