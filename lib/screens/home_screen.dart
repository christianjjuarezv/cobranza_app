import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/api_service.dart';
import '../services/printer_service.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _apiService = ApiService();
  final PrinterService _printerService = PrinterService();

  String userName = '';

  List<Map<String, dynamic>> clientes = [];
  Map<String, dynamic>? clienteSeleccionado;

  List<Map<String, dynamic>> recibos = [];
  double totalAbonos = 0.0;

  DateTime? fechaSeleccionada;
  bool cargando = false;
  String mensaje = '';

  @override
  void initState() {
    super.initState();
    cargarUsuario();
    cargarClientes();
  }

  Future<void> cargarUsuario() async {
    final nombre = await _apiService.getUserName();
    setState(() {
      userName = nombre ?? '';
    });
  }

  Future<void> cerrarSesion() async {
    await _apiService.logout();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> cargarClientes() async {
    try {
      final data = await _apiService.obtenerClientes();
      setState(() {
        clientes = data;
      });
    } catch (_) {
      setState(() {
        mensaje = 'No se pudieron cargar los clientes';
      });
    }
  }

  Future<void> seleccionarFecha() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        fechaSeleccionada = picked;
      });
    }
  }

  Future<void> mostrarCobranza() async {
    if (clienteSeleccionado == null || fechaSeleccionada == null) {
      setState(() {
        mensaje = 'Selecciona cliente y fecha';
      });
      return;
    }

    setState(() {
      cargando = true;
      mensaje = '';
      recibos = [];
      totalAbonos = 0.0;
    });

    final fecha = DateFormat('yyyy-MM-dd').format(fechaSeleccionada!);

    try {
      final int clienteId = clienteSeleccionado!['clave'];

      final lista =
          await _apiService.obtenerCobranza(clienteId, fecha);

      double total = 0.0;
      for (final r in lista) {
        total += double.tryParse(r['abonos'].toString()) ?? 0.0;
      }

      setState(() {
        recibos = lista;
        totalAbonos = total;
        mensaje =
            lista.isEmpty ? 'No hay cobranza para ese cliente y fecha' : '';
      });
    } catch (_) {
      setState(() {
        mensaje =
            'No existe cobranza para el cliente y fecha seleccionados';
      });
    } finally {
      setState(() {
        cargando = false;
      });
    }
  }

  /// =========================
  /// IMPRIMIR TICKET
  /// =========================
  Future<void> imprimirTicket() async {
    if (fechaSeleccionada == null || clienteSeleccionado == null) return;

    try {
      final fechaCobro =
          DateFormat('yyyy-MM-dd').format(fechaSeleccionada!);
      final cliente = clienteSeleccionado!['nombre'];

      await _printerService.imprimirTicket(
        context: context,
        cliente: cliente,
        fechaCobro: fechaCobro,
        recibos: recibos,
        total: totalAbonos,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recibos de Cobranza'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: cerrarSesion,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bienvenido',
                  style: Theme.of(context).textTheme.titleMedium),
              Text(userName,
                  style: Theme.of(context).textTheme.headlineSmall),

              const SizedBox(height: 16),

              /// CLIENTE
              Autocomplete<Map<String, dynamic>>(
                displayStringForOption: (c) => c['nombre'] ?? '',
                optionsBuilder: (text) {
                  if (text.text.isEmpty) {
                    return const Iterable<Map<String, dynamic>>.empty();
                  }
                  return clientes.where((c) =>
                      c['nombre']
                          .toString()
                          .toLowerCase()
                          .contains(text.text.toLowerCase()));
                },
                onSelected: (c) {
                  setState(() {
                    clienteSeleccionado = c;
                  });
                },
                fieldViewBuilder:
                    (context, controller, focusNode, _) {
                  return TextField(
                    controller: controller,
                    focusNode: focusNode,
                    decoration: const InputDecoration(
                      labelText: 'Buscar cliente',
                      prefixIcon: Icon(Icons.search),
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),

              /// FECHA
              ElevatedButton(
                onPressed: seleccionarFecha,
                child: Text(
                  fechaSeleccionada == null
                      ? 'Seleccionar fecha'
                      : DateFormat('yyyy-MM-dd')
                          .format(fechaSeleccionada!),
                ),
              ),

              const SizedBox(height: 12),

              ElevatedButton(
                onPressed: mostrarCobranza,
                child: const Text('Mostrar cobranza'),
              ),

              if (mensaje.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(mensaje),
              ],

              if (cargando)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: Center(child: CircularProgressIndicator()),
                ),

              /// ===== LISTA DE RECIBOS =====
              if (recibos.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Text(
                  'Detalle de cobranza',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const Divider(),

                ...recibos.map((r) {
                  return ListTile(
                    dense: true,
                    title: Text(
                        '${r['serie']}-${r['documento']}'),
                    subtitle: Text(r['des_mov'] ?? ''),
                    trailing: Text(
                      NumberFormat.currency(
                        symbol: '\$ ',
                        decimalDigits: 2,
                      ).format(
                        double.tryParse(
                                r['abonos'].toString()) ??
                            0,
                      ),
                    ),
                  );
                }),

                const Divider(),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Total: \$ ${NumberFormat("#,##0.00", "en_US").format(totalAbonos)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: imprimirTicket,
                    icon: const Icon(Icons.print),
                    label: const Text('Imprimir ticket'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
