import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/movie.dart';
import '../providers/seats_provider.dart';
import '../services/api_service.dart';
import '../utils/format.dart';
import 'seats_screen.dart';

class MovieDetailScreen extends StatelessWidget {
  const MovieDetailScreen({super.key, required this.movie});

  final Movie movie;

  void _openSeats(BuildContext context, Showtime showtime) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider(
          create: (ctx) =>
              SeatsProvider(ctx.read<ApiService>())..load(showtime.id),
          child: const SeatsScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(movie.title)),
      body: ListView(
        children: [
          SizedBox(
            height: 320,
            width: double.infinity,
            child: Image.network(
              movie.posterUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Center(child: Icon(Icons.movie, size: 64)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(movie.title, style: textTheme.headlineSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final genre in movie.genres) Chip(label: Text(genre)),
                    Chip(label: Text('${movie.durationMin} min')),
                    Chip(label: Text(movie.rating)),
                  ],
                ),
                const SizedBox(height: 16),
                Text(movie.synopsis, style: textTheme.bodyMedium),
                const SizedBox(height: 24),
                Text('Funciones', style: textTheme.titleMedium),
                const SizedBox(height: 8),
                if (movie.showtimes.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('No hay funciones disponibles'),
                  )
                else
                  for (final showtime in movie.showtimes)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.schedule),
                        title: Text(formatShowtime(showtime.startsAt)),
                        subtitle: Text(showtime.theaterName),
                        trailing: Text(
                          formatCop(showtime.basePriceCop),
                          style: textTheme.titleSmall,
                        ),
                        onTap: () => _openSeats(context, showtime),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
