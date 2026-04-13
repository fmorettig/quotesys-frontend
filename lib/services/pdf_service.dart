import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/presupuesto_model.dart';
import '../models/cliente_model.dart';

class PdfService {
  static Future<bool> generarPresupuestoPDF({
    required Cliente cliente,
    required String concepto,
    required String subConcepto,
    required List<ItemCotizacion> partidas,
    required double tasa,
    required String numeroPresupuesto,
    required String usuarioNombre,
  }) async {
    try {
      final pdf = pw.Document();
      
      // 1. Carga de recursos en paralelo (MANTENIDO)
      final results = await Future.wait([
        PdfGoogleFonts.poppinsRegular(),
        PdfGoogleFonts.poppinsBold(),
        rootBundle.load('assets/logo.png').catchError((_) => ByteData(0)),
        rootBundle.load('assets/fondo.png').catchError((_) => ByteData(0)),
      ]);

      final fontRegular = results[0] as pw.Font;
      final fontBold = results[1] as pw.Font;
      final logoBytes = (results[2] as ByteData);
      final fondoBytes = (results[3] as ByteData);

      pw.MemoryImage? logo = logoBytes.lengthInBytes > 0 ? pw.MemoryImage(logoBytes.buffer.asUint8List()) : null;
      pw.MemoryImage? fondo = fondoBytes.lengthInBytes > 0 ? pw.MemoryImage(fondoBytes.buffer.asUint8List()) : null;

      // 2. Cálculos y Formatos (MANTENIDO)
      double totalUsd = partidas.fold(0, (sum, item) => sum + (item.precioUnitario * item.cantidad));
      double totalBs = totalUsd * tasa;

      final now = DateTime.now();
      String fechaActual = DateFormat("dd 'de' MMMM 'de' yyyy", 'es').format(now);
      
      final usdFormat = NumberFormat.currency(locale: 'en_US', symbol: r'$');
      final bsFormat = NumberFormat.currency(locale: 'es_VE', symbol: 'Bs.');

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero, 
          theme: pw.ThemeData.withFont(base: fontRegular, bold: fontBold),
          build: (pw.Context context) {
            final pageWidth = context.page.pageFormat.width;

            return pw.Stack( // STACK PARA QUE EL FONDO NO EMPUJE EL CONTENIDO
              children: [
                
                // --- CAPA 1: FONDO (REGULA AQUÍ EL ALTO Y ANCHO) ---
                if (fondo != null)
                  pw.Positioned(
                    top: 0,
                    left: 0,
                    child: pw.Image(
                      fondo, 
                      width: pageWidth, 
                      height: 250, // <--- AJUSTA ESTE ALTO PARA EL FONDO.PNG
                      fit: pw.BoxFit.fill,
                    ),
                  ),

                // --- CAPA 2: TODO EL CONTENIDO ---
                pw.Column(
                  children: [
                    // --- ENCABEZADO ---
                    pw.Container(
                      height: 170, // Reducido para que lo de abajo suba
                      width: pageWidth,
                      padding: const pw.EdgeInsets.fromLTRB(40, 40, 40, 0),
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          if (logo != null) 
                            pw.Image(logo, width: 210) 
                          else 
                            pw.SizedBox(width: 210),
                          
                          pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.end,
                            children: [
                              pw.Text("PRESUPUESTO", 
                                style: pw.TextStyle(color: PdfColors.white, fontSize: 28, font: fontBold)
                              ),
                              pw.SizedBox(height: 5),
                              pw.Container(
                                padding: const pw.EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                                decoration: pw.BoxDecoration(
                                  color: const PdfColor.fromInt(0xFF03A9F4),
                                  borderRadius: pw.BorderRadius.circular(8),
                                ),
                                child: pw.Text(numeroPresupuesto, 
                                  style: pw.TextStyle(color: PdfColors.white, font: fontBold, fontSize: 11)
                                ),
                              ),
                              pw.SizedBox(height: 10),
                              _buildHeaderRow("FECHA:", fechaActual),
                              _buildHeaderRow("ELABORADO POR:", usuarioNombre),
                              _buildHeaderRow("VÁLIDO POR:", "48 HORAS"),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // --- CUERPO (CLIENTE Y CONCEPTO MÁS ARRIBA) ---
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 10), // Reducido de 15 a 10
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Row(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Expanded(
                                child: _buildInfoSection("CLIENTE:", [
                                  cliente.nombre,
                                  if (cliente.email != null && cliente.email!.isNotEmpty) cliente.email!,
                                  if (cliente.telefono != null && cliente.telefono!.isNotEmpty) cliente.telefono!,
                                  if (cliente.direccion != null && cliente.direccion!.isNotEmpty) cliente.direccion!,
                                ], fontBold),
                              ),
                              pw.Container(height: 40, width: 1, color: PdfColors.grey300),
                              pw.SizedBox(width: 30),
                              pw.Expanded(
                                child: _buildInfoSection("CONCEPTO:", [
                                  concepto,
                                  subConcepto,
                                ], fontBold),
                              ),
                            ],
                          ),
                          
                          pw.SizedBox(height: 25),

                          // TABLA DE PARTIDAS (MANTENIDO)
                          pw.TableHelper.fromTextArray(
                            headerStyle: pw.TextStyle(color: PdfColors.white, font: fontBold, fontSize: 10),
                            headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF111419)),
                            headers: ['CANT.', 'CONCEPTO / DESCRIPCIÓN', 'PRECIO UNIT.', 'TOTAL'],
                            columnWidths: {
                              0: const pw.FixedColumnWidth(45),
                              1: const pw.FlexColumnWidth(),
                              2: const pw.FixedColumnWidth(90),
                              3: const pw.FixedColumnWidth(90),
                            },
                            cellAlignment: pw.Alignment.centerLeft,
                            cellStyle: const pw.TextStyle(fontSize: 9),
                            data: partidas.map((item) => [
                              item.cantidad.toString(),
                              pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text(item.nombre, style: pw.TextStyle(font: fontBold)),
                                  if (item.descripcion != null && item.descripcion!.isNotEmpty)
                                    pw.Text(item.descripcion!, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                                ],
                              ),
                              usdFormat.format(item.precioUnitario),
                              usdFormat.format(item.precioUnitario * item.cantidad),
                            ]).toList(),
                          ),

                          pw.SizedBox(height: 30),

                          // CUADRO DE TOTALES (MANTENIDO)
                          pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.end,
                            children: [
                              pw.Container(
                                width: 240,
                                padding: const pw.EdgeInsets.all(15),
                                decoration: pw.BoxDecoration(
                                  color: const PdfColor.fromInt(0xFF16191E),
                                  borderRadius: pw.BorderRadius.circular(10),
                                ),
                                child: pw.Column(
                                  children: [
                                    _buildTotalRow("Tasa Ref.", "Bs. ${tasa.toStringAsFixed(2)}", PdfColors.grey500),
                                    pw.Padding(
                                      padding: const pw.EdgeInsets.symmetric(vertical: 6),
                                      child: pw.Divider(color: PdfColors.grey800, thickness: 0.5),
                                    ),
                                    _buildTotalRow("TOTAL USD", usdFormat.format(totalUsd), PdfColors.white, isBold: true),
                                    pw.SizedBox(height: 5),
                                    _buildTotalRow("TOTAL BS", bsFormat.format(totalBs), const PdfColor.fromInt(0xFF00E676), isBold: true),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    
                    pw.Spacer(),
                    
                    // FOOTER
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 20),
                      child: pw.Text("QuoteSys - Barquisimeto, Venezuela", 
                        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500)
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      );

      await Printing.layoutPdf(onLayout: (format) async => pdf.save(), name: 'Presupuesto_$numeroPresupuesto');
      return true;
    } catch (e) {
      print("Error PDF: $e");
      return false;
    }
  }

  // --- WIDGETS AUXILIARES (RESTAURADOS COMPLETOS) ---

  static pw.Widget _buildHeaderRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.Text(label, style: const pw.TextStyle(color: PdfColors.white, fontSize: 9)),
          pw.SizedBox(width: 8),
          pw.Text(value, style: const pw.TextStyle(color: PdfColors.white, fontSize: 9)),
        ],
      ),
    );
  }

  static pw.Widget _buildInfoSection(String title, List<String> lines, pw.Font bold) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(title, style: pw.TextStyle(font: bold, fontSize: 10, color: PdfColors.grey700)),
        pw.SizedBox(height: 4),
        ...lines.map((l) => pw.Text(l, style: const pw.TextStyle(fontSize: 10))),
      ],
    );
  }

  static pw.Widget _buildTotalRow(String label, String value, PdfColor color, {bool isBold = false}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: pw.TextStyle(color: color, fontSize: 10)),
        pw.Text(value, style: pw.TextStyle(
          color: color, 
          fontSize: 11, 
          fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal
        )),
      ],
    );
  }
}