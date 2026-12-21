import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/seat.dart';
import '../providers/orders_provider.dart';
import '../providers/seats_provider.dart';
import '../utils/format.dart';
import 'checkout_screen.dart';

class SeatsScreen extends StatelessWidget {
  const SeatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SeatsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(provider.data?.movieTitle ?? 'Selecciona tus sillas'),
      ),
      body: _buildBody(context, provider),
      bottomNavigationBar:
          provider.data == null ? null : _BottomBar(provider: provider),
    );
  }

  Widget _buildBody(BuildContext context, SeatsProvider provider) {
    if (provider.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48),
            const SizedBox(height: 12),
            Text(provider.error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: provider.reload,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    final data = provider.data!;
    if (data.seats.isEmpty) {
      return const Center(child: Text('Esta sala no tiene sillas configuradas'));
    }

    // Agrupa las sillas por fila (A, B, C...) conservando el orden del backend.
    final rows = <String, List<Seat>>{};
    for (final seat in data.seats) {
      rows.putIfAbsent(seat.row, () => []).add(seat);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            '${data.theaterName} · ${formatShowtime(data.startsAt)}',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 16),
          // Indicador de pantalla
          Container(
            height: 6,
            margin: const EdgeInsets.symmetric(horizontal: 40),
            decoration: BoxDecoration(
              color: Colors.white54,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 4),
          Text('PANTALLA', style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 16),
          // FittedBox reduce el mapa si no cabe en pantallas angostas.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                for (final entry in rows.entries)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 24,
                        child: Text(
                          entry.key,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                      for (final seat in entry.value) _SeatTile(seat: seat),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const _Legend(),
        ],
      ),
    );
  }
}

class _SeatTile extends StatelessWidget {
  const _SeatTile({required this.seat});

  final Seat seat;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SeatsProvider>();
    final selected = provider.isSelected(seat);

    final Color color;
    if (seat.taken) {
      color = Colors.grey.shade700;
    } else if (selected) {
      color = Colors.amber;
    } else {
      color = Colors.green;
    }

    return GestureDetector(
      onTap: () {
        final ok = context.read<SeatsProvider>().toggle(seat);
        if (!ok && !seat.taken) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Máximo ${SeatsProvider.maxSeats} sillas por compra',
              ),
            ),
          );
        }
      },
      child: Container(
        width: 30,
        height: 30,
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(6),
          border: seat.type == 'VIP'
              ? Border.all(color: Colors.amber.shade200, width: 2)
              : null,
        ),
        alignment: Alignment.center,
        child: seat.type == 'ACCESSIBLE'
            ? const Icon(Icons.accessible, size: 16, color: Colors.black87)
            : Text(
                '${seat.number}',
                style: const TextStyle(fontSize: 11, color: Colors.black87),
              ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Color color, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 6),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        );

    return Wrap(
      spacing: 16,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        item(Colors.green, 'Libre'),
        item(Colors.grey.shade700, 'Ocupada'),
        item(Colors.amber, 'Seleccionada'),
      ],
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.provider});

  final SeatsProvider provider;

  /// Reserva las sillas (POST /orders) y abre el checkout.
  Future<void> _continue(BuildContext context) async {
    final orders = context.read<OrdersProvider>();
    final seats = context.read<SeatsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final order = await orders.createOrder(
      seats.data!.id,
      seats.selectedSeats.map((s) => s.id).toList(),
    );

    if (order == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(orders.error ?? 'No se pudieron reservar las sillas')),
      );
      // Alguien pudo tomar una silla: se refresca el mapa.
      await seats.reload();
      return;
    }

    final paid = await navigator.push<bool>(
      MaterialPageRoute(builder: (_) => CheckoutScreen(order: order)),
    );

    // Si no pagó (volvió atrás o venció), se liberan las sillas y se refresca.
    if (paid != true) {
      await orders.cancelOrder(order.id);
      await seats.reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = provider.selectedSeats.length;
    final busy = context.watch<OrdersProvider>().busy;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    count == 0
                        ? 'Elige tus sillas'
                        : '$count ${count == 1 ? 'silla' : 'sillas'}',
                  ),
                  if (count > 0)
                    Text(
                      formatCop(provider.total),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                ],
              ),
            ),
            FilledButton(
              onPressed: (count == 0 || busy) ? null : () => _continue(context),
              child: busy
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Continuar'),
            ),
          ],
        ),
      ),
    );
  }
}
