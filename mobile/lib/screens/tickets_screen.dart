import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/order.dart';
import '../providers/orders_provider.dart';
import '../utils/format.dart';
import 'order_detail_screen.dart';

/// Historial de compras pagadas.
class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrdersProvider>().loadMyOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrdersProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Mis entradas')),
      body: _buildBody(context, provider),
    );
  }

  Widget _buildBody(BuildContext context, OrdersProvider provider) {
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
              onPressed: provider.loadMyOrders,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    if (provider.orders.isEmpty) {
      return const Center(child: Text('Aún no has comprado entradas'));
    }

    return RefreshIndicator(
      onRefresh: provider.loadMyOrders,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount: provider.orders.length,
        itemBuilder: (context, index) =>
            _OrderTile(order: provider.orders[index]),
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final when = order.startsAt != null ? formatShowtime(order.startsAt!) : '';

    return Card(
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            width: 44,
            height: 64,
            child: order.posterUrl == null
                ? const Icon(Icons.movie)
                : Image.network(
                    order.posterUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(Icons.movie),
                  ),
          ),
        ),
        title: Text(order.movieTitle ?? 'Función'),
        subtitle: Text('$when\nSillas: ${order.seatsLabel}'),
        isThreeLine: true,
        trailing: Text(formatCop(order.totalCop)),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => OrderDetailScreen(order: order)),
        ),
      ),
    );
  }
}
