import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/order.dart';
import '../providers/orders_provider.dart';
import '../utils/format.dart';
import '../utils/validators.dart';
import '../widgets/app_text_field.dart';
import '../widgets/primary_button.dart';
import 'order_detail_screen.dart';

/// Resumen de la reserva + pago simulado. Se cierra con:
///  - true  si el pago fue aprobado,
///  - false/null si el usuario volvió atrás o la reserva venció.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.order});

  final Order order;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cardCtrl = TextEditingController();
  String _method = 'CARD';

  Timer? _timer;
  late Duration _remaining;

  Duration _calcRemaining() => widget.order.expiresAt.difference(DateTime.now());

  @override
  void initState() {
    super.initState();
    _remaining = _calcRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final remaining = _calcRemaining();
      if (remaining <= Duration.zero) {
        _timer?.cancel();
        _onExpired();
      } else {
        setState(() => _remaining = remaining);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cardCtrl.dispose();
    super.dispose();
  }

  void _onExpired() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('La reserva venció. Elige tus sillas de nuevo.')),
    );
    Navigator.of(context).pop(false);
  }

  Future<void> _pay() async {
    if (_method == 'CARD' && !_formKey.currentState!.validate()) return;

    final orders = context.read<OrdersProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final paid = await orders.pay(
      widget.order.id,
      _method,
      cardNumber: _method == 'CARD' ? _cardCtrl.text.replaceAll(' ', '') : null,
    );

    if (paid == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(orders.error ?? 'No se pudo procesar el pago')),
      );
      // 410 = la reserva ya venció en el servidor.
      if (orders.errorStatus == 410) navigator.pop(false);
      return;
    }

    _timer?.cancel();
    navigator.pushReplacement(
      MaterialPageRoute(
        builder: (_) => OrderDetailScreen(order: paid, justPaid: true),
      ),
      result: true,
    );
  }

  String _formatRemaining() {
    final minutes = _remaining.inMinutes.toString().padLeft(2, '0');
    final seconds = (_remaining.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final busy = context.watch<OrdersProvider>().busy;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Confirmar compra')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.timer_outlined),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tus sillas están reservadas. Tienes ${_formatRemaining()} para pagar.',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(order.movieTitle ?? 'Función',
                            style: textTheme.titleMedium),
                        const SizedBox(height: 4),
                        if (order.theaterName != null && order.startsAt != null)
                          Text(
                            '${order.theaterName} · ${formatShowtime(order.startsAt!)}',
                          ),
                        const SizedBox(height: 8),
                        Text('Sillas: ${order.seatsLabel}'),
                        const Divider(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total'),
                            Text(formatCop(order.totalCop),
                                style: textTheme.titleMedium),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text('Método de pago', style: textTheme.titleSmall),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'CARD',
                      label: Text('Tarjeta'),
                      icon: Icon(Icons.credit_card),
                    ),
                    ButtonSegment(
                      value: 'NEQUI',
                      label: Text('Nequi'),
                      icon: Icon(Icons.phone_android),
                    ),
                    ButtonSegment(
                      value: 'PSE',
                      label: Text('PSE'),
                      icon: Icon(Icons.account_balance),
                    ),
                  ],
                  selected: {_method},
                  onSelectionChanged: (selection) =>
                      setState(() => _method = selection.first),
                ),
                const SizedBox(height: 16),
                if (_method == 'CARD')
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        AppTextField(
                          controller: _cardCtrl,
                          label: 'Número de tarjeta',
                          icon: Icons.credit_card,
                          keyboardType: TextInputType.number,
                          validator: Validators.cardNumber,
                          onSubmitted: (_) => _pay(),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Simulación: una tarjeta que termina en 0000 es rechazada.',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  )
                else
                  Text(
                    'Pago simulado: no se cobra nada real.',
                    style: textTheme.bodySmall,
                  ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'Pagar ${formatCop(order.totalCop)}',
                  loading: busy,
                  onPressed: _pay,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
