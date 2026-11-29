import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/factura_model.dart';
import '../models/cliente_model.dart';
import '../models/presupuesto_model.dart';
import 'pdf_service.dart';

class TicketPdfService {
  static pw.MemoryImage? _logoTicketCache;

  static Future<bool> generarFacturaPDF({
    required Cliente cliente,
    required Factura factura,
    required List<ItemCotizacion> partidas,
    required String usuarioNombre,
  }) async {
    final sw = Stopwatch()..start();
    try {
      await PdfService.cargarRecursosBase();

      if (_logoTicketCache == null) {
        try {
          final ByteData bytes = await rootBundle.load('assets/logot.png');
          _logoTicketCache = pw.MemoryImage(bytes.buffer.asUint8List());
        } catch (_) {}
      }

      debugPrint("⏱️ Ticket recursos cargados en ${sw.elapsedMilliseconds}ms");

      final pdf = pw.Document();
      final logo = _logoTicketCache;
      final mtiLogo = PdfService.mtiLogoCache;

      final String autorFormateado = PdfService.formatearNombre(usuarioNombre);
      final String clienteFormateado = PdfService.formatearNombre(cliente.nombre);

      final usdFormat = NumberFormat.simpleCurrency(locale: 'en_US');
      final bsFormat = NumberFormat.currency(locale: 'es_VE', symbol: 'Bs.');
      final String fechaFactura = DateFormat("dd/MM/yyyy HH:mm").format(
        factura.fechaEmision,
      );

      double totalBsCalculado = factura.subtotalUsd * factura.tasaBcvMomento;

      final ticketFormat = PdfPageFormat(227, 700, marginAll: 15);

      pdf.addPage(
        pw.Page(
          pageFormat: ticketFormat,
          theme: pw.ThemeData.withFont(
            base: PdfService.fontRegular!,
            bold: PdfService.fontBold!,
          ),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                if (logo != null) pw.Container(height: 40, child: pw.Image(logo)),
                pw.SizedBox(height: 5),
                pw.Text(
                  "QuoteSys",
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  "Servicios Informáticos",
                  style: const pw.TextStyle(fontSize: 7),
                ),
                pw.SizedBox(height: 10),
                pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),
                _buildTicketRow("TICKET:", factura.numeroFactura, isBold: true),
                _buildTicketRow("CLIENTE:", clienteFormateado),
                _buildTicketRow("FECHA:", fechaFactura),
                _buildTicketRow("ELABORADO POR:", autorFormateado, fontSize: 8),
                pw.SizedBox(height: 5),
                pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),
                pw.SizedBox(height: 5),
                pw.Column(
                  children: partidas
                      .map(
                        (item) => pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(vertical: 2),
                          child: pw.Row(
                            mainAxisAlignment:
                                pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Expanded(
                                child: pw.Text(
                                  "${item.cantidad}x ${item.nombre}",
                                  style: const pw.TextStyle(fontSize: 8),
                                ),
                              ),
                              pw.Text(
                                usdFormat.format(
                                  item.precioUnitario * item.cantidad,
                                ),
                                style: pw.TextStyle(
                                  fontSize: 8,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
                pw.SizedBox(height: 10),
                pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),
                _buildTicketRow(
                  "TOTAL USD:",
                  usdFormat.format(factura.subtotalUsd),
                  isBold: true,
                  fontSize: 11,
                ),
                _buildTicketRow(
                  "Tasa BCV:",
                  bsFormat.format(factura.tasaBcvMomento),
                  fontSize: 7,
                ),
                _buildTicketRow(
                  "TOTAL BS:",
                  bsFormat.format(totalBsCalculado),
                  isBold: true,
                  fontSize: 11,
                ),
                pw.SizedBox(height: 18),
                pw.Text(
                  "GRACIAS POR TU CONFIANZA",
                  style: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  "Barquisimeto, Venezuela",
                  style: const pw.TextStyle(fontSize: 6),
                ),
                pw.SizedBox(height: 10),
                pw.Divider(thickness: 0.3, color: PdfColors.grey400),
                pw.SizedBox(height: 4),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text(
                      "Desarrollado por",
                      style: const pw.TextStyle(
                        fontSize: 6,
                        color: PdfColors.grey600,
                      ),
                    ),
                    if (mtiLogo != null) ...[
                      pw.SizedBox(width: 4),
                      pw.Image(mtiLogo, height: 10),
                    ],
                  ],
                ),
              ],
            );
          },
        ),
      );

      final Uint8List pdfBytes = await pdf.save();
      debugPrint("⏱️ Ticket pdf.save() listo en ${sw.elapsedMilliseconds}ms");

      await Printing.layoutPdf(
        format: ticketFormat,
        onLayout: (format) async => pdfBytes,
        name: 'Ticket_${factura.numeroFactura}',
      );
      return true;
    } catch (e) {
      debugPrint("Error PDF: $e");
      return false;
    }
  }

  static pw.Widget _buildTicketRow(
    String label,
    String value, {
    bool isBold = false,
    double fontSize = 8,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? pw.FontWeight.bold : null,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? pw.FontWeight.bold : null,
            ),
          ),
        ],
      ),
    );
  }
}