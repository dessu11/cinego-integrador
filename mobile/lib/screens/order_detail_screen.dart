import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/order.dart';
import '../utils/format.dart';

/// Detalle de una compra con el QR de cada entrada.
/// [justPaid] = true cuando se muestra justo después de pagar.
class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({
    super.key,
    required this.order,
    this.justPaid = false,
  });

  final Order order;
  final bool justPaid;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      // Después de pagar no se vuelve al checkout: se regresa a la cartelera.
      canPop: !justPaid,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).popUntil((route) => route.isFirst);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(justPaid ? 'Compra confirmada' : 'Mis entradas'),
          automaticallyImplyLeading: !justPaid,
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (justPaid) ...[
                    const Icon(Icons.check_circle, size: 64, color: Colors.green),
                    const SizedBox(height: 8),
                    Text(
                      '¡Compra exitosa!',
                      textAlign: TextAlign.center,
                      style: textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(order.movieTitle ?? 'Función', style: textTheme.titleLarge),
                  const SizedBox(height: 4),
                  if (order.theaterName != null && order.startsAt != null)
                    Text('${order.theaterName} · ${formatShowtime(order.startsAt!)}'),
                  if (order.paymentReference != null)
                    Text('Referencia de pago: ${order.paymentReference}'),
                  Text('Total: ${formatCop(order.totalCop)}'),
                  const SizedBox(height: 16),
                  for (final ticket in order.tickets) _TicketCard(ticket: ticket),
                  if (justPaid) ...[
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: () => Navigator.of(context)
                          .popUntil((route) => route.isFirst),
                      child: const Text('Ir a la cartelera'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket});

  final OrderTicket ticket;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // El QR necesita fondo blanco para poder escanearse.
            QrImageView(
              data: ticket.qrCode ?? 'sin-codigo',
              size: 120,
              backgroundColor: Colors.white,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Silla ${ticket.label}', style: textTheme.titleMedium),
                  Text(ticket.typeLabel),
                  Text(formatCop(ticket.priceCop)),
                  const SizedBox(height: 8),
                  Text(
                    ticket.qrCode ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
