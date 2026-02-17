import 'package:flutter/material.dart';
import 'package:blue_thermal_printer_plus/blue_thermal_printer_plus.dart';
import 'package:intl/intl.dart';

class PrinterService {
  final BlueThermalPrinterPlus _printer = BlueThermalPrinterPlus();

  /// =========================
  /// NORMALIZAR TEXTO (Ñ, acentos)
  /// =========================
  String _fixText(String text) {
    return text
        .replaceAll('Ñ', 'N')
        .replaceAll('ñ', 'n')
        .replaceAll('Á', 'A')
        .replaceAll('É', 'E')
        .replaceAll('Í', 'I')
        .replaceAll('Ó', 'O')
        .replaceAll('Ú', 'U')
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u');
  }

  /// =========================
  /// CONECTAR CON SELECTOR VISUAL
  /// =========================
  Future<void> _conectar(BuildContext context) async {
    final devices = await _printer.getBondedDevices();

    if (devices.isEmpty) {
      throw Exception('No hay impresoras emparejadas');
    }

    final device = await showModalBottomSheet(
      context: context,
      builder: (_) {
        return SafeArea(
          child: ListView(
            children: devices.map((d) {
              return ListTile(
                leading: const Icon(Icons.print),
                title: Text(d.name ?? 'Impresora'),
                subtitle: Text(d.address ?? ''),
                onTap: () => Navigator.pop(context, d),
              );
            }).toList(),
          ),
        );
      },
    );

    if (device == null) {
      throw Exception('No se seleccionó impresora');
    }

    try {
      await _printer.connect(device);
    } catch (_) {
      throw Exception('No se pudo conectar con la impresora');
    }
  }

  /// =========================
  /// IMPRIMIR TICKET COBRANZA 55mm
  /// =========================
  Future<void> imprimirTicket({
    required BuildContext context,
    required String cliente,
    required String fechaCobro,
    required List<Map<String, dynamic>> recibos,
    required double total,
  }) async {
    await _conectar(context);

    final formato = NumberFormat('#,##0.00');

    // ===== ENCABEZADO =====
    _printer.printCustom('D I M E C O M', 2, 1);
    _printer.printCustom(
      _fixText('Dist. Medico y Comercializadora'),
      1,
      1,
    );
    _printer.printCustom(
      _fixText('Telefono: 123456789'),
      1,
      1,
    );

    _printer.printNewLine();
    _printer.write('--------------------------------\n');

    _printer.write('Cliente : ${_fixText(cliente)}\n');
    _printer.write('Fecha Cob: $fechaCobro\n');
    _printer.write(
      'Fecha Imp: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}\n',
    );

    _printer.write('--------------------------------\n');
    _printer.printCustom(
      _fixText('RECIBO DE COBRANZA'),
      1,
      1,
    );
    _printer.write('--------------------------------\n');

    // ===== CABECERA TABLA =====
    _printer.write('DOCUM.   F.PAGO        IMPORTE\n');
    _printer.write('--------------------------------\n');

    // ===== DETALLE =====
    for (final r in recibos) {
      final documento =
          '${r['serie']}-${r['documento']}'.padRight(10);

      final formaPago =
          _fixText(r['des_mov'].toString()).padRight(12);

      final abono = formato
          .format(double.tryParse(r['abonos'].toString()) ?? 0)
          .padLeft(10);

      _printer.write('$documento$formaPago$abono\n');
    }

    _printer.write('--------------------------------\n');

    // ===== TOTAL =====
    final totalTxt = formato.format(total).padLeft(10);
    _printer.write('TOTAL RECIBO        \$ $totalTxt\n');

    _printer.printNewLine();
    _printer.printCustom(
      _fixText('Gracias por su pago'),
      1,
      1,
    );

    _printer.printNewLine();
    _printer.printNewLine();
    _printer.printNewLine();
  }
}
