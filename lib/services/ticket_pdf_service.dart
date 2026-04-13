import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/factura_model.dart';
import '../models/cliente_model.dart';
import '../models/presupuesto_model.dart';

class TicketPdfService {
  static Future<bool> generarFacturaPDF({
    required Cliente cliente,
    required Factura factura,
    required List<ItemCotizacion> partidas,
    String usuarioNombre = 'Usuario Desconocido',
  }) async {
    try {
      final pdf = pw.Document();
      
      pw.MemoryImage? logo;
      try {
        final ByteData bytes = await rootBundle.load('assets/logot.png');
        logo = pw.MemoryImage(bytes.buffer.asUint8List());
      } catch (e) {
        print("Logo no cargado");
      }

      final usdFormat = NumberFormat.simpleCurrency(locale: 'en_US');
      final bsFormat = NumberFormat.currency(locale: 'es_VE', symbol: 'Bs.');
      final String fechaFactura = DateFormat("dd/MM/yyyy HH:mm").format(factura.fechaEmision);

 
      double totalBsCalculado = factura.subtotalUsd * factura.tasaBcvMomento;

      final ticketFormat = PdfPageFormat(
        227, 
        700, 
        marginAll: 15
      );

      pdf.addPage(
        pw.Page(
          pageFormat: ticketFormat,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                // ENCABEZADO
                if (logo != null) pw.Container(height: 40, child: pw.Image(logo)),
                pw.SizedBox(height: 5),
                pw.Text("QuoteSys", style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                pw.Text("Servicios Informáticos", style: const pw.TextStyle(fontSize: 7)),
                
                pw.SizedBox(height: 10),
                pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),
                
                _buildTicketRow("TICKET:", factura.numeroFactura, isBold: true),
                _buildTicketRow("CLIENTE:", cliente.nombre.toUpperCase()),
                _buildTicketRow("FECHA:", fechaFactura),
                _buildTicketRow("ELABORADO POR:", usuarioNombre, fontSize: 8),
                
                pw.SizedBox(height: 5),
                pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),
                pw.SizedBox(height: 5),

                // PARTIDAS
                pw.Column(
                  children: partidas.map((item) => pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 2),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            "${item.cantidad}x ${item.nombre}", 
                            style: const pw.TextStyle(fontSize: 8)
                          )
                        ),
                        pw.Text(
                          usdFormat.format(item.precioUnitario * item.cantidad), 
                          style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)
                        ),
                      ],
                    ),
                  )).toList(),
                ),

                pw.SizedBox(height: 10),
                pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),

              
                _buildTicketRow("TOTAL USD:", usdFormat.format(factura.subtotalUsd), isBold: true, fontSize: 11),
                
                
                _buildTicketRow("Tasa BCV:", bsFormat.format(factura.tasaBcvMomento), fontSize: 7),
                // Resultado: 29.615,95 Bs.
                _buildTicketRow("TOTAL BS:", bsFormat.format(totalBsCalculado), isBold: true, fontSize: 11),

                pw.SizedBox(height: 20),
                
                // PIE
                pw.Text("GRACIAS POR TU CONFIANZA", 
                  style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                pw.Text("Barquisimeto, Venezuela", style: const pw.TextStyle(fontSize: 6)),
              ],
            );
          },
        ),
      );

      await Printing.layoutPdf(
        onLayout: (format) async => pdf.save(), 
        name: 'Ticket_${factura.numeroFactura}'
      );
      return true;
    } catch (e) {
      print("Error PDF: $e");
      return false;
    }
  }

  static pw.Widget _buildTicketRow(String label, String value, {bool isBold = false, double fontSize = 8}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(fontSize: fontSize, fontWeight: isBold ? pw.FontWeight.bold : null)),
          pw.Text(value, style: pw.TextStyle(fontSize: fontSize, fontWeight: isBold ? pw.FontWeight.bold : null)),
        ],
      ),
    );
  }
}