import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:pryandroid/database/order_dao.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final _dao = OrderDao();
  // TODO: reemplazar por el usuario logueado (SharedPreferences). Por ahora:
  static const int _idUsuario = 1;

  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  Map<String, int> _markers = {}; // yyyy-MM-dd -> count
  List<Map<String, dynamic>> _ordersOfDay = [];

  String _ymd(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  Future<void> _loadMarkersForMonth(DateTime month) async {
    final from = DateTime(month.year, month.month, 1);
    final to = DateTime(month.year, month.month + 1, 0);
    _markers = await _dao.countByDay(
      idUsuario: _idUsuario,
      fromYmd: _ymd(from),
      toYmd: _ymd(to),
    );
    if (mounted) setState(() {});
  }

  Future<void> _loadOrdersForSelectedDay() async {
    _ordersOfDay = await _dao.listByDay(
      idUsuario: _idUsuario,
      ymd: _ymd(_selectedDay),
    );
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime(_focusedDay.year, _focusedDay.month, _focusedDay.day);
    Future(() async {
      await _loadMarkersForMonth(_focusedDay);
      await _loadOrdersForSelectedDay();
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget markerBuilder(DateTime date) {
    final c = _markers[_ymd(date)] ?? 0;
    if (c == 0) return const SizedBox.shrink();
    return Container(
      decoration: const BoxDecoration(
        color: Colors.pinkAccent,       
        shape: BoxShape.circle,
      ),
      padding: const EdgeInsets.all(6),
      child: Text(
        '$c',
        style: const TextStyle(
          color: Colors.white,              
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders Calendar'),
        backgroundColor: Colors.pinkAccent,
        centerTitle: true,
        foregroundColor: Colors.white, // texto/íconos blancos
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(
          color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600
        ),
      ),

      body: Column(
        children: [
          TableCalendar(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2035, 12, 31),
            focusedDay: _focusedDay,
            selectedDayPredicate: (d) => isSameDay(d, _selectedDay),
            onDaySelected: (selected, focused) async {
              setState(() {
                _selectedDay = DateTime(selected.year, selected.month, selected.day);
                _focusedDay = focused;
              });
              await _loadOrdersForSelectedDay();
            },
            onPageChanged: (focused) async {
              _focusedDay = focused;
              await _loadMarkersForMonth(focused);
            },
            calendarFormat: CalendarFormat.month,
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: TextStyle(               
                color: Colors.pinkAccent,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
              leftChevronIcon: Icon(                   
                Icons.chevron_left, color: Colors.pinkAccent
              ),
              rightChevronIcon: Icon(                 
                Icons.chevron_right, color: Colors.pinkAccent
              ),
            ),

            startingDayOfWeek: StartingDayOfWeek.monday,
            availableGestures: AvailableGestures.all,
            calendarBuilders: CalendarBuilders(
              markerBuilder: (context, date, events) => markerBuilder(date),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _ordersOfDay.isEmpty
                ? const Center(child: Text('No orders on this day'))
                : ListView.builder(
                    itemCount: _ordersOfDay.length,
                    itemBuilder: (_, i) {
                      final o = _ordersOfDay[i];
                      final id = o['id_orden'] as int;
                      final total = (o['total'] as num).toDouble();
                      final metodo = (o['metodo_pago'] ?? '-') as String;
                      final tipo = (o['tipo_entrega'] ?? '-') as String;
                      final timeStr = (o['fecha'] as String).substring(11, 16); // hh:mm

                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        elevation: 2,
                        child: ListTile(
                          leading: const Icon(Icons.receipt_long, color: Colors.pinkAccent),
                          title: Text('Order #$id • $timeStr'),
                          subtitle: Text('$metodo • $tipo'),
                          trailing: Text('${total.toStringAsFixed(2)}\$',
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          onTap: () => _showOrderDetail(id),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showOrderDetail(int idOrden) async {
    final lines = await _dao.linesOfOrder(idOrden);
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: const [
                    Icon(Icons.list_alt, color: Colors.pinkAccent),
                    SizedBox(width: 8),
                    Text('Order detail', style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 12),
                ...lines.map((l) {
                  final qty = l['cantidad'] as int;
                  final nombre = (l['nombre'] ?? '-') as String;
                  final sub = (l['subtotal'] as num).toDouble();
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text('$qty x $nombre')),
                        Text('${sub.toStringAsFixed(2)}\$'),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }
}
