import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pryandroid/database/order_dao.dart';
import 'package:pryandroid/database/cart_dao.dart';
import 'package:pryandroid/models/order.dart';
import 'package:pryandroid/models/order_line.dart';

class CheckoutArgs {
  final List<OrderLine> lines;
  final bool fromCart; // true si viene del carrito
  CheckoutArgs({required this.lines, this.fromCart = false});
}

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String _entrega = 'pickup'; // pickup | delivery
  String _direccion = 'KOI, Thé IFL';
  String _metodoPago = 'ABA BANK';

  final _orderDao = OrderDao();
  final _cartDao = CartDao(); // para limpiar carrito si viene de cart

  double _subtotal(List<OrderLine> lines) =>
      lines.fold(0.0, (acc, l) => acc + l.subtotal);

  Future<void> _selectDialog({
    required String title,
    required String current,
    required List<String> options,
    required void Function(String) onSelected,
  }) async {
    String selected = current;
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: options.length,
            itemBuilder: (_, i) {
              final opt = options[i];
              final isSel = opt == selected;
              return ListTile(
                leading: Icon(
                  isSel ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: isSel ? Colors.pinkAccent : Colors.grey,
                ),
                title: Text(opt),
                onTap: () {
                  selected = opt;
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
      ),
    );
    onSelected(selected);
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as CheckoutArgs;
    final lines = args.lines;

    final subtotal = _subtotal(lines);
    final vat = subtotal * 0.07;
    final total = subtotal + vat;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.pinkAccent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: const Text('Checkout',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Toggle Pickup / Delivery
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor:
                        _entrega == 'pickup' ? Colors.pinkAccent : Colors.white,
                    foregroundColor:
                        _entrega == 'pickup' ? Colors.white : Colors.pinkAccent,
                    side: const BorderSide(color: Colors.pinkAccent, width: 2),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => setState(() => _entrega = 'pickup'),
                  child: const Text('Pickup'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor:
                        _entrega == 'delivery' ? Colors.pinkAccent : Colors.white,
                    foregroundColor:
                        _entrega == 'delivery' ? Colors.white : Colors.pinkAccent,
                    side: const BorderSide(color: Colors.pinkAccent, width: 2),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => setState(() => _entrega = 'delivery'),
                  child: const Text('Delivery'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Address / Shop address
          _CardRow(
            title: _entrega == 'pickup' ? 'Shop Address' : 'Address',
            value: _direccion,
            actionLabel: _entrega == 'pickup' ? 'Select' : 'Edit',
            onTapAction: () async {
              final options = [
                'KOI, Thé IFL',
                'KOI, Thé Toul Kork',
                'KOI, Thé Santhormok',
                'KOI, Thé Eden Garden',
                'KOI, Olympic',
              ];
              await _selectDialog(
                title: 'Select',
                current: _direccion,
                options: options,
                onSelected: (v) => setState(() => _direccion = v),
              );
            },
          ),
          const SizedBox(height: 12),

          // Payment
          _CardRow(
            title: 'Payment',
            value: _metodoPago,
            actionLabel: 'Select',
            onTapAction: () async {
              final options = ['ABA BANK', 'Cash', 'Wing', 'Acleda'];
              await _selectDialog(
                title: 'Select',
                current: _metodoPago,
                options: options,
                onSelected: (v) => setState(() => _metodoPago = v),
              );
            },
          ),
          const SizedBox(height: 16),

          // Summary Items
          const Text('Summary Items',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...lines.map((l) => Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${l.cantidad}x ${l.nombre}'),
                  Text('${l.subtotal.toStringAsFixed(2)}\$'),
                ],
              )),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Sub total'),
              Text('${subtotal.toStringAsFixed(2)}\$'),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('VAT'),
              Text('${vat.toStringAsFixed(2)}\$'),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              Text('${total.toStringAsFixed(2)}\$',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),

          // Pay button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.pinkAccent,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(40)),
              ),
              onPressed: () async {
                // TODO: usa el id del usuario logueado (SharedPreferences). Por ahora 1.
                const idUsuario = 1;

                final header = Order(
                  idUsuario: idUsuario,
                  fechaIso: DateTime.now().toIso8601String(),
                  tipoEntrega: _entrega,
                  direccion: _direccion,
                  metodoPago: _metodoPago,
                  subtotal: subtotal,
                  vat: vat,
                  total: total,
                );

                final idOrden = await _orderDao.createOrder(
                  header: header,
                  lines: lines,
                );

                // Si vino del carrito, vacía carrito
                if (args.fromCart) {
                  await _cartDao.clear();
                }

                if (!mounted) return;
                Navigator.pushReplacementNamed(
                  context,
                  '/payment_success',
                  arguments: idOrden,
                );
              },
              child: const Text('Pay',
                  style:
                      TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardRow extends StatelessWidget {
  final String title;
  final String value;
  final String actionLabel;
  final VoidCallback onTapAction;

  const _CardRow({
    required this.title,
    required this.value,
    required this.actionLabel,
    required this.onTapAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.amber[400],
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(value,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.black)),
                )
              ],
            ),
          ),
          GestureDetector(
            onTap: onTapAction,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.0),
              child: Text('Select',
                  style: TextStyle(
                      color: Colors.pinkAccent, fontWeight: FontWeight.bold)),
            ),
          )
        ],
      ),
    );
  }
}
