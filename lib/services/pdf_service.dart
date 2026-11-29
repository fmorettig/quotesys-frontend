import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/presupuesto_model.dart';
import '../models/cliente_model.dart';

class PdfService {
  // Caché en memoria (fuentes e imágenes locales, 0 descargas de internet)
  static pw.Font? fontRegular;
  static pw.Font? fontBold;
  static pw.MemoryImage? _logoCache;
  static pw.MemoryImage? _fondoCache;
  static pw.MemoryImage? mtiLogoCache;

  /// Estandariza cualquier nombre a formato Título (ej: "filippo moretti" -> "Filippo Moretti")
  static String formatearNombre(String texto) {
    final limpio = texto.trim();
    if (limpio.isEmpty) return "Usuario";
    return limpio
        .split(RegExp(r'\s+'))
        .map((palabra) => palabra.isEmpty
            ? ''
            : '${palabra[0].toUpperCase()}${palabra.substring(1).toLowerCase()}')
        .join(' ');
  }

  static Future<void> cargarRecursosBase() async {
    if (fontRegular == null || fontBold == null) {
      try {
        final regularData = await rootBundle.load('assets/fonts/Poppins-Regular.ttf');
        final boldData = await rootBundle.load('assets/fonts/Poppins-Bold.ttf');
        fontRegular = pw.Font.ttf(regularData);
        fontBold = pw.Font.ttf(boldData);
      } catch (e) {
        debugPrint("No se encontraron fuentes locales, usando Helvetica: $e");
        fontRegular = pw.Font.helvetica();
        fontBold = pw.Font.helveticaBold();
      }
    }

    mtiLogoCache ??= await _cargarImagen('assets/personal_monotipo1.png');
  }

  static Future<pw.MemoryImage?> _cargarImagen(String path) async {
    try {
      final bytes = await rootBundle.load(path);
      if (bytes.lengthInBytes > 0) {
        return pw.MemoryImage(bytes.buffer.asUint8List());
      }
    } catch (_) {}
    return null;
  }

  static Future<bool> generarPresupuestoPDF({
    required Cliente cliente,
    required String concepto,
    required String subConcepto,
    required List<ItemCotizacion> partidas,
    required double tasa,
    required String numeroPresupuesto,
    required String usuarioNombre,
  }) async {
    final sw = Stopwatch()..start();
    try {
      await cargarRecursosBase();
      _logoCache ??= await _cargarImagen('assets/logo.png');
      _fondoCache ??= await _cargarImagen('assets/fondo.png');

      final fRegular = fontRegular!;
      final fBold = fontBold!;
      final logo = _logoCache;
      final fondo = _fondoCache;
      final mtiLogo = mtiLogoCache;

      final String autorFormateado = formatearNombre(usuarioNombre);
      final String clienteFormateado = formatearNombre(cliente.nombre);

      double totalUsd = partidas.fold(
        0,
        (sum, item) => sum + (item.precioUnitario * item.cantidad),
      );
      double totalBs = totalUsd * tasa;

      final now = DateTime.now();
      String fechaActual = DateFormat("dd 'de' MMMM 'de' yyyy", 'es').format(now);

      final usdFormat = NumberFormat.currency(locale: 'en_US', symbol: r'$');
      final bsFormat = NumberFormat.currency(locale: 'es_VE', symbol: 'Bs.');

      Future<Uint8List> construirDocumento(PdfPageFormat format) async {
        final pdf = pw.Document();
        final pageFormatSinMargen = format.copyWith(
          marginTop: 0,
          marginBottom: 0,
          marginLeft: 0,
          marginRight: 0,
        );

        pdf.addPage(
          pw.Page(
            pageFormat: pageFormatSinMargen,
            margin: pw.EdgeInsets.zero,
            theme: pw.ThemeData.withFont(base: fRegular, bold: fBold),
            build: (pw.Context context) {
              return pw.Stack(
                children: [
                  // --- CAPA 1: FONDO DE BORDE A BORDE ---
                  if (fondo != null)
                    pw.Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: pw.Image(
                        fondo,
                        height: 215,
                        fit: pw.BoxFit.fill,
                      ),
                    ),

                  // --- CAPA 2: CONTENIDO ANCLADO A TODA LA PÁGINA ---
                  pw.Positioned.fill(
                    child: pw.Column(
                      children: [
                        // --- ENCABEZADO ---
                        pw.Container(
                          height: 175,
                          width: double.infinity,
                          padding: const pw.EdgeInsets.fromLTRB(40, 35, 40, 0),
                          child: pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              if (logo != null)
                                pw.Image(logo, width: 205)
                              else
                                pw.SizedBox(width: 205),
                              pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.end,
                                children: [
                                  pw.Text(
                                    "PRESUPUESTO",
                                    style: pw.TextStyle(
                                      color: PdfColors.white,
                                      fontSize: 28,
                                      font: fBold,
                                    ),
                                  ),
                                  pw.SizedBox(height: 5),
                                  pw.Container(
                                    padding: const pw.EdgeInsets.symmetric(
                                      horizontal: 15,
                                      vertical: 5,
                                    ),
                                    decoration: pw.BoxDecoration(
                                      color: const PdfColor.fromInt(0xFF03A9F4),
                                      borderRadius: pw.BorderRadius.circular(8),
                                    ),
                                    child: pw.Text(
                                      numeroPresupuesto,
                                      style: pw.TextStyle(
                                        color: PdfColors.white,
                                        font: fBold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  pw.SizedBox(height: 10),
                                  _buildHeaderRow("FECHA:", fechaActual),
                                  _buildHeaderRow("ELABORADO POR:", autorFormateado),
                                  _buildHeaderRow("VÁLIDO POR:", "48 HORAS"),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // --- CUERPO ---
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 40,
                            vertical: 15,
                          ),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Row(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Expanded(
                                    child: _buildInfoSection(
                                      "CLIENTE:",
                                      [
                                        clienteFormateado,
                                        if (cliente.email != null &&
                                            cliente.email!.isNotEmpty)
                                          cliente.email!,
                                        if (cliente.telefono != null &&
                                            cliente.telefono!.isNotEmpty)
                                          cliente.telefono!,
                                        if (cliente.direccion != null &&
                                            cliente.direccion!.isNotEmpty)
                                          cliente.direccion!,
                                      ],
                                      fBold,
                                    ),
                                  ),
                                  pw.Container(
                                    height: 40,
                                    width: 1,
                                    color: PdfColors.grey300,
                                  ),
                                  pw.SizedBox(width: 30),
                                  pw.Expanded(
                                    child: _buildInfoSection(
                                      "CONCEPTO:",
                                      [
                                        concepto,
                                        if (subConcepto.isNotEmpty) subConcepto,
                                      ],
                                      fBold,
                                    ),
                                  ),
                                ],
                              ),
                              pw.SizedBox(height: 25),
                              pw.TableHelper.fromTextArray(
                                headerStyle: pw.TextStyle(
                                  color: PdfColors.white,
                                  font: fBold,
                                  fontSize: 10,
                                ),
                                headerDecoration: const pw.BoxDecoration(
                                  color: PdfColor.fromInt(0xFF111419),
                                ),
                                headers: [
                                  'CANT.',
                                  'CONCEPTO / DESCRIPCIÓN',
                                  'PRECIO UNIT.',
                                  'TOTAL',
                                ],
                                columnWidths: {
                                  0: const pw.FixedColumnWidth(45),
                                  1: const pw.FlexColumnWidth(),
                                  2: const pw.FixedColumnWidth(90),
                                  3: const pw.FixedColumnWidth(90),
                                },
                                cellAlignment: pw.Alignment.centerLeft,
                                cellStyle: const pw.TextStyle(fontSize: 9),
                                data: partidas
                                    .map(
                                      (item) => [
                                        item.cantidad.toString(),
                                        pw.Column(
                                          crossAxisAlignment:
                                              pw.CrossAxisAlignment.start,
                                          children: [
                                            pw.Text(
                                              item.nombre,
                                              style: pw.TextStyle(font: fBold),
                                            ),
                                            if (item.descripcion != null &&
                                                item.descripcion!.isNotEmpty)
                                              pw.Text(
                                                item.descripcion!,
                                                style: const pw.TextStyle(
                                                  fontSize: 8,
                                                  color: PdfColors.grey700,
                                                ),
                                              ),
                                          ],
                                        ),
                                        usdFormat.format(item.precioUnitario),
                                        usdFormat.format(
                                          item.precioUnitario * item.cantidad,
                                        ),
                                      ],
                                    )
                                    .toList(),
                              ),
                              pw.SizedBox(height: 30),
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
                                        _buildTotalRow(
                                          "Tasa Ref.",
                                          "Bs. ${tasa.toStringAsFixed(2)}",
                                          PdfColors.grey500,
                                        ),
                                        pw.Padding(
                                          padding: const pw.EdgeInsets.symmetric(
                                            vertical: 6,
                                          ),
                                          child: pw.Divider(
                                            color: PdfColors.grey800,
                                            thickness: 0.5,
                                          ),
                                        ),
                                        _buildTotalRow(
                                          "TOTAL USD",
                                          usdFormat.format(totalUsd),
                                          PdfColors.white,
                                          isBold: true,
                                        ),
                                        pw.SizedBox(height: 5),
                                        _buildTotalRow(
                                          "TOTAL BS",
                                          bsFormat.format(totalBs),
                                          const PdfColor.fromInt(0xFF00E676),
                                          isBold: true,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        pw.Spacer(),

                        // --- FOOTER VISIBLE CON MARCA MTI ---
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(bottom: 24),
                          child: pw.Column(
                            children: [
                              pw.Container(
                                width: 180,
                                height: 0.5,
                                color: PdfColors.grey300,
                              ),
                              pw.SizedBox(height: 8),
                              pw.Row(
                                mainAxisAlignment: pw.MainAxisAlignment.center,
                                crossAxisAlignment: pw.CrossAxisAlignment.center,
                                children: [
                                  pw.Text(
                                    "Desarrollado por",
                                    style: const pw.TextStyle(
                                      fontSize: 8,
                                      color: PdfColors.grey600,
                                    ),
                                  ),
                                  if (mtiLogo != null) ...[
                                    pw.SizedBox(width: 6),
                                    pw.Image(mtiLogo, height: 14),
                                  ],
                                ],
                              ),
                              pw.SizedBox(height: 4),
                              pw.Text(
                                "QuoteSys - Barquisimeto, Venezuela",
                                style: const pw.TextStyle(
                                  fontSize: 7,
                                  color: PdfColors.grey500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        );

        return pdf.save();
      }

      debugPrint("⏱️ Recursos Presupuesto listos en ${sw.elapsedMilliseconds}ms");
      await Printing.layoutPdf(
        format: PdfPageFormat.letter,
        onLayout: (format) => construirDocumento(format),
        name: 'Presupuesto_$numeroPresupuesto',
      );
      return true;
    } catch (e) {
      debugPrint("Error PDF: $e");
      return false;
    }
  }

  static pw.Widget _buildHeaderRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(color: PdfColors.white, fontSize: 9),
          ),
          pw.SizedBox(width: 8),
          pw.Text(
            value,
            style: const pw.TextStyle(color: PdfColors.white, fontSize: 9),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildInfoSection(
    String title,
    List<String> lines,
    pw.Font bold,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          title,
          style: pw.TextStyle(
            font: bold,
            fontSize: 10,
            color: PdfColors.grey700,
          ),
        ),
        pw.SizedBox(height: 4),
        ...lines.map((l) => pw.Text(l, style: const pw.TextStyle(fontSize: 10))),
      ],
    );
  }

  static pw.Widget _buildTotalRow(
    String label,
    String value,
    PdfColor color, {
    bool isBold = false,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: pw.TextStyle(color: color, fontSize: 10)),
        pw.Text(
          value,
          style: pw.TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      ],
    );
  }
}