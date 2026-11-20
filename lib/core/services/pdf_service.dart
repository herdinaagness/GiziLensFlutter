import 'dart:io';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

class PdfService {
  static Future<void> generateNutritionReport({
    required String motherName,
    String motherCondition = 'Hamil',
    String motherAllergies = 'Tidak Ada',
    required List<Map<String, dynamic>> motherLogs,
    required List<Map<String, dynamic>> motherGrowth,
    required List<Map<String, dynamic>> childrenData, // List of {name: '', ageText: '', allergiesText: '', logs: [], growth: []}
    bool isFullDetail = false,
  }) async {
    final pdf = pw.Document();

    final font = await PdfGoogleFonts.poppinsRegular();
    final boldFont = await PdfGoogleFonts.poppinsBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        isFullDetail ? 'Laporan Detail Audit Gizi & RAG AI' : 'Laporan Nutrisi & Pertumbuhan',
                        style: pw.TextStyle(font: boldFont, fontSize: 18, color: PdfColors.teal800),
                      ),
                      pw.Text(
                        isFullDetail ? 'Audit Komprehensif Evaluasi AI, TKPI & RAG' : 'Ringkasan Konsumsi & Pertumbuhan Gizilens',
                        style: pw.TextStyle(font: font, fontSize: 9.5, color: PdfColors.grey600),
                      ),
                    ],
                  ),
                  pw.Text(
                    DateFormat('dd MMMM yyyy').format(DateTime.now()),
                    style: pw.TextStyle(font: font, fontSize: 10.5, color: PdfColors.grey700),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 14),
            
            // Mother Section Header with Full Clinical Parameters
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: pw.BoxDecoration(
                color: PdfColors.teal50,
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: PdfColors.teal200, width: 0.8),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Text('Profil: ', style: pw.TextStyle(font: boldFont, fontSize: 9.5, color: PdfColors.teal900)),
                  pw.Text('$motherName (IBU)  |  ', style: pw.TextStyle(font: font, fontSize: 9.5, color: PdfColors.teal900)),
                  pw.Text('Kondisi: ', style: pw.TextStyle(font: boldFont, fontSize: 9.5, color: PdfColors.teal900)),
                  pw.Text('$motherCondition  |  ', style: pw.TextStyle(font: font, fontSize: 9.5, color: PdfColors.teal900)),
                  pw.Text('Riwayat Alergi: ', style: pw.TextStyle(font: boldFont, fontSize: 9.5, color: PdfColors.teal900)),
                  pw.Text(
                    motherAllergies.isNotEmpty ? motherAllergies : 'Tidak Ada',
                    style: pw.TextStyle(
                      font: boldFont,
                      fontSize: 9.5,
                      color: (motherAllergies.isNotEmpty && motherAllergies.toLowerCase() != 'tidak ada' && motherAllergies != '-')
                          ? PdfColors.red800
                          : PdfColors.teal900,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 8),
            _buildSummary(motherLogs, font, boldFont),
            pw.SizedBox(height: 12),
            pw.Text(isFullDetail ? 'Detail Riwayat Konsumsi & Evaluasi AI:' : 'Riwayat Konsumsi:', style: pw.TextStyle(font: boldFont, fontSize: 11)),
            pw.SizedBox(height: 6),
            isFullDetail
                ? _buildFullDetailLogs(motherLogs, font, boldFont)
                : _buildLogsTable(motherLogs, font, boldFont),
            pw.SizedBox(height: 12),
            pw.Text('Riwayat Pertumbuhan:', style: pw.TextStyle(font: boldFont, fontSize: 11)),
            pw.SizedBox(height: 4),
            _buildGrowthTable(motherGrowth, font, boldFont),
            
            pw.SizedBox(height: 24),

            // Children Sections
            for (var child in childrenData) ...[
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: pw.BoxDecoration(
                  color: PdfColors.orange50,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: PdfColors.orange200, width: 0.8),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text('Profil: ', style: pw.TextStyle(font: boldFont, fontSize: 9.5, color: PdfColors.orange900)),
                    pw.Text('${child['name']} (ANAK)  |  ', style: pw.TextStyle(font: font, fontSize: 9.5, color: PdfColors.orange900)),
                    pw.Text('Usia: ', style: pw.TextStyle(font: boldFont, fontSize: 9.5, color: PdfColors.orange900)),
                    pw.Text('${child['ageText'] ?? '-'}  |  ', style: pw.TextStyle(font: font, fontSize: 9.5, color: PdfColors.orange900)),
                    pw.Text('Riwayat Alergi: ', style: pw.TextStyle(font: boldFont, fontSize: 9.5, color: PdfColors.orange900)),
                    pw.Text(
                      child['allergiesText'] != null && child['allergiesText'].toString().isNotEmpty
                          ? child['allergiesText'].toString()
                          : 'Tidak Ada',
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 9.5,
                        color: (child['allergiesText'] != null && child['allergiesText'].toString().toLowerCase().contains('alergi') && !child['allergiesText'].toString().toLowerCase().contains('tidak'))
                            ? PdfColors.red800
                            : PdfColors.orange900,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 8),
              _buildSummary(child['logs'], font, boldFont),
              pw.SizedBox(height: 12),
              pw.Text(isFullDetail ? 'Detail Riwayat Konsumsi & Evaluasi AI:' : 'Riwayat Konsumsi:', style: pw.TextStyle(font: boldFont, fontSize: 11)),
              pw.SizedBox(height: 6),
              isFullDetail
                  ? _buildFullDetailLogs(child['logs'], font, boldFont)
                  : _buildLogsTable(child['logs'], font, boldFont),
              pw.SizedBox(height: 12),
              pw.Text('Riwayat Pertumbuhan:', style: pw.TextStyle(font: boldFont, fontSize: 11)),
              pw.SizedBox(height: 4),
              _buildGrowthTable(child['growth'], font, boldFont),
              pw.SizedBox(height: 24),
            ],
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: isFullDetail
          ? 'Laporan_Detail_Gizilens_${DateFormat('yyyyMMdd').format(DateTime.now())}.pdf'
          : 'Laporan_Ringkasan_Gizilens_${DateFormat('yyyyMMdd').format(DateTime.now())}.pdf',
    );
  }

  static pw.Widget _buildSummary(List<Map<String, dynamic>> logs, pw.Font font, pw.Font boldFont) {
    double totalCal = 0;
    double totalProt = 0;
    double totalCarbs = 0;
    double totalFat = 0;

    for (var log in logs) {
      totalCal += double.tryParse(log['calories']?.toString() ?? '0') ?? 0.0;
      totalProt += double.tryParse(log['protein']?.toString() ?? '0') ?? 0.0;
      totalCarbs += double.tryParse(log['carbs']?.toString() ?? '0') ?? 0.0;
      totalFat += double.tryParse(log['fat']?.toString() ?? '0') ?? 0.0;
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
        children: [
          _buildSummaryItem('Total Kalori', '${totalCal.toStringAsFixed(0)} kkal', boldFont, font),
          _buildSummaryItem('Total Protein', '${totalProt.toStringAsFixed(1)}g', boldFont, font),
          _buildSummaryItem('Total Karbo', '${totalCarbs.toStringAsFixed(1)}g', boldFont, font),
          _buildSummaryItem('Total Lemak', '${totalFat.toStringAsFixed(1)}g', boldFont, font),
        ],
      ),
    );
  }

  static pw.Widget _buildSummaryItem(String label, String value, pw.Font boldFont, pw.Font font) {
    return pw.Column(
      children: [
        pw.Text(label, style: pw.TextStyle(font: font, fontSize: 9, color: PdfColors.grey700)),
        pw.SizedBox(height: 2),
        pw.Text(value, style: pw.TextStyle(font: boldFont, fontSize: 12, color: PdfColors.teal800)),
      ],
    );
  }

  static pw.Widget _buildLogsTable(List<Map<String, dynamic>> logs, pw.Font font, pw.Font boldFont) {
    if (logs.isEmpty) return pw.Text('Belum ada data konsumsi.', style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey));

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.teal50),
          children: [
            pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Tanggal', style: pw.TextStyle(font: boldFont, fontSize: 9))),
            pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Makanan', style: pw.TextStyle(font: boldFont, fontSize: 9))),
            pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Kalori', style: pw.TextStyle(font: boldFont, fontSize: 9))),
            pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Protein', style: pw.TextStyle(font: boldFont, fontSize: 9))),
            pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Status AI', style: pw.TextStyle(font: boldFont, fontSize: 9))),
          ],
        ),
        for (var log in logs)
          pw.TableRow(
            children: [
              pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(log['date'] ?? '-', style: pw.TextStyle(font: font, fontSize: 8))),
              pw.Padding(
                padding: const pw.EdgeInsets.all(5),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(log['name'] ?? '-', style: pw.TextStyle(font: boldFont, fontSize: 8)),
                    if (log['image_name'] != null && log['image_name'].toString().isNotEmpty && log['image_name'] != '-')
                      pw.Text('File: ${log['image_name']}', style: pw.TextStyle(font: font, fontSize: 6.5, color: PdfColors.blueGrey700)),
                    if (log['user_notes'] != null && log['user_notes'].toString().isNotEmpty && log['user_notes'] != '-')
                      pw.Text('Note: ${log['user_notes']}', style: pw.TextStyle(font: font, fontSize: 6.5, fontStyle: pw.FontStyle.italic, color: PdfColors.grey700)),
                  ],
                ),
              ),
              pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${log['calories']} kkal', style: pw.TextStyle(font: font, fontSize: 8))),
              pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${log['protein']}g', style: pw.TextStyle(font: font, fontSize: 8))),
              pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(log['status'] ?? 'DIANJURKAN', style: pw.TextStyle(font: boldFont, fontSize: 8, color: PdfColors.teal700))),
            ],
          ),
      ],
    );
  }

  static pw.Widget _buildFullDetailLogs(List<Map<String, dynamic>> logs, pw.Font font, pw.Font boldFont) {
    if (logs.isEmpty) {
      return pw.Text('Belum ada data konsumsi makanan.', style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey600));
    }

    return pw.Column(
      children: logs.map((log) {
        final status = (log['status'] ?? 'DIANJURKAN').toString().toUpperCase();
        PdfColor badgeBg = PdfColors.teal100;
        PdfColor badgeText = PdfColors.teal900;
        if (status.contains('HINDARI')) {
          badgeBg = PdfColors.red100;
          badgeText = PdfColors.red900;
        } else if (status.contains('PERHATIAN')) {
          badgeBg = PdfColors.orange100;
          badgeText = PdfColors.orange900;
        }

        final compositionList = log['composition'] as List? ?? [];

        return pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 12),
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey300, width: 1),
            borderRadius: pw.BorderRadius.circular(8),
            color: PdfColors.grey50,
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header Row: Food Name + Date + Status Badge
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          log['name'] ?? 'Makanan',
                          style: pw.TextStyle(font: boldFont, fontSize: 12, color: PdfColors.blueGrey900),
                        ),
                        pw.Text(
                          'Waktu Konsumsi: ${log['date']}',
                          style: pw.TextStyle(font: font, fontSize: 8.5, color: PdfColors.grey600),
                        ),
                      ],
                    ),
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: pw.BoxDecoration(
                      color: badgeBg,
                      borderRadius: pw.BorderRadius.circular(6),
                    ),
                    child: pw.Text(
                      status,
                      style: pw.TextStyle(font: boldFont, fontSize: 8.5, color: badgeText),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 6),

              // Multimodal Input Information Box (Traceability Masukan Ganda)
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: pw.BoxDecoration(
                  color: PdfColors.blue50,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: PdfColors.blue200, width: 0.8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      children: [
                        pw.Text('Nama File Citra : ', style: pw.TextStyle(font: boldFont, fontSize: 8, color: PdfColors.blue900)),
                        pw.Expanded(
                          child: pw.Text(
                            (log['image_name'] != null && log['image_name'].toString().isNotEmpty)
                                ? log['image_name'].toString()
                                : (log['photo_url'] != null ? log['photo_url'].toString().split('/').last : '-'),
                            style: pw.TextStyle(font: font, fontSize: 8, color: PdfColors.blueGrey900),
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 2),
                    pw.Row(
                      children: [
                        pw.Text('Catatan Pengguna : ', style: pw.TextStyle(font: boldFont, fontSize: 8, color: PdfColors.blue900)),
                        pw.Expanded(
                          child: pw.Text(
                            (log['user_notes'] != null && log['user_notes'].toString().trim().isNotEmpty && log['user_notes'] != '-')
                                ? '"${log['user_notes']}"'
                                : 'Tidak ada catatan teks',
                            style: pw.TextStyle(font: font, fontSize: 8, fontStyle: pw.FontStyle.italic, color: PdfColors.blueGrey900),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 6),

              // AI Reasoning Notes Box
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  color: PdfColors.white,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: PdfColors.grey200),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Alasan & Analisis Rekomendasi AI:', style: pw.TextStyle(font: boldFont, fontSize: 8.5, color: PdfColors.teal800)),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      log['notes'] ?? 'Tidak ada catatan AI.',
                      style: pw.TextStyle(font: font, fontSize: 8, color: PdfColors.grey800),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 6),

              // Comprehensive Nutrients Box (Makro & Mikronutrien TKPI)
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Kalori: ${log['calories']} kkal', style: pw.TextStyle(font: boldFont, fontSize: 7.5, color: PdfColors.teal900)),
                        pw.Text('Protein: ${log['protein']}g', style: pw.TextStyle(font: font, fontSize: 7.5)),
                        pw.Text('Lemak: ${log['fat']}g', style: pw.TextStyle(font: font, fontSize: 7.5)),
                        pw.Text('Karbohidrat: ${log['carbs']}g', style: pw.TextStyle(font: font, fontSize: 7.5)),
                        pw.Text('Serat: ${log['fiber'] ?? 0}g', style: pw.TextStyle(font: font, fontSize: 7.5)),
                      ],
                    ),
                    pw.SizedBox(height: 3),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('Air: ${log['water'] ?? 0}g', style: pw.TextStyle(font: font, fontSize: 6.8, color: PdfColors.grey800)),
                        pw.Text('Abu: ${log['ash'] ?? 0}g', style: pw.TextStyle(font: font, fontSize: 6.8, color: PdfColors.grey800)),
                        pw.Text('Kalsium: ${log['calcium'] ?? 0}mg', style: pw.TextStyle(font: font, fontSize: 6.8, color: PdfColors.grey800)),
                        pw.Text('Fosfor: ${log['phosphorus'] ?? 0}mg', style: pw.TextStyle(font: font, fontSize: 6.8, color: PdfColors.grey800)),
                        pw.Text('Besi: ${log['iron'] ?? 0}mg', style: pw.TextStyle(font: font, fontSize: 6.8, color: PdfColors.grey800)),
                        pw.Text('Natrium: ${log['sodium'] ?? 0}mg', style: pw.TextStyle(font: font, fontSize: 6.8, color: PdfColors.grey800)),
                        pw.Text('Kalium: ${log['potassium'] ?? 0}mg', style: pw.TextStyle(font: font, fontSize: 6.8, color: PdfColors.grey800)),
                        pw.Text('Seng: ${log['zinc'] ?? 0}mg', style: pw.TextStyle(font: font, fontSize: 6.8, color: PdfColors.grey800)),
                        pw.Text('Vit B1: ${log['vit_b1'] ?? 0}mg', style: pw.TextStyle(font: font, fontSize: 6.8, color: PdfColors.grey800)),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 6),

              // Composition RAG Audit Table
              if (compositionList.isNotEmpty) ...[
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Rincian Komposisi & Evaluasi Matching TKPI (Audit RAG):', style: pw.TextStyle(font: boldFont, fontSize: 8, color: PdfColors.blueGrey900)),
                    pw.Text('Standar: Kemenkes RI (11 Kelompok) & FAO Multi-Facet', style: pw.TextStyle(font: font, fontSize: 6.5, fontStyle: pw.FontStyle.italic, color: PdfColors.grey700)),
                  ],
                ),
                pw.SizedBox(height: 4),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
                  columnWidths: const {
                    0: pw.FlexColumnWidth(2.3), // Masukan Vision AI + Kategori Kemenkes
                    1: pw.FlexColumnWidth(2.5), // Padanan TKPI + Kategori Metadata
                    2: pw.FlexColumnWidth(2.2), // Audit Skor Formula (S_final = S_vec + B_lek - P_kat - P_bntk)
                    3: pw.FlexColumnWidth(1.2), // Porsi & Kalori
                    4: pw.FlexColumnWidth(1.5), // Makronutrien
                    5: pw.FlexColumnWidth(2.0), // Mikronutrien & Mineral
                  },
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.teal50),
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(3), child: pw.Text('Bahan (Vision AI)', style: pw.TextStyle(font: boldFont, fontSize: 6.5))),
                        pw.Padding(padding: const pw.EdgeInsets.all(3), child: pw.Text('Padanan TKPI (DB)', style: pw.TextStyle(font: boldFont, fontSize: 6.5))),
                        pw.Padding(padding: const pw.EdgeInsets.all(3), child: pw.Text('Audit Skor RAG (Formula)', style: pw.TextStyle(font: boldFont, fontSize: 6.5))),
                        pw.Padding(padding: const pw.EdgeInsets.all(3), child: pw.Text('Porsi / Kalori', style: pw.TextStyle(font: boldFont, fontSize: 6.5))),
                        pw.Padding(padding: const pw.EdgeInsets.all(3), child: pw.Text('Makro (P/L/K)', style: pw.TextStyle(font: boldFont, fontSize: 6.5))),
                        pw.Padding(padding: const pw.EdgeInsets.all(3), child: pw.Text('Mineral & Mikro', style: pw.TextStyle(font: boldFont, fontSize: 6.5))),
                      ],
                    ),
                    for (var item in compositionList) ...[
                      pw.TableRow(
                        children: [
                          // Col 0: Detected + Kategori Kemenkes & Faset
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(3),
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(item['detected_name']?.toString() ?? (item['detected']?.toString() ?? '-'), style: pw.TextStyle(font: boldFont, fontSize: 6.5)),
                                if (item['detected_category'] != null && item['detected_category'].toString().isNotEmpty)
                                  pw.Text('[${item['detected_category']}${item['detected_processing'] != null ? " • ${item['detected_processing']}" : ""}]', style: pw.TextStyle(font: font, fontSize: 5.5, color: PdfColors.blueGrey800)),
                              ],
                            ),
                          ),
                          // Col 1: Matched + Kode + Kategori TKPI + Tipe Bahan
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(3),
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(item['matched_name']?.toString() ?? (item['matched']?.toString() ?? '-'), style: pw.TextStyle(font: boldFont, fontSize: 6.5)),
                                pw.Text(
                                  '[Kode: ${item['kode'] ?? '-'}] [${item['kategori'] ?? '-'}${item['tipe_bahan'] != null && item['tipe_bahan'].toString().isNotEmpty ? " • ${item['tipe_bahan']}" : ""}]',
                                  style: pw.TextStyle(font: font, fontSize: 5.5, color: PdfColors.grey700),
                                ),
                              ],
                            ),
                          ),
                          // Col 2: Audit Skor Formula S_final = S_vec + B_lek - P_kat - P_bntk
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(3),
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                  'S_final: ${item['rag_score'] != null ? (double.tryParse(item['rag_score'].toString())?.toStringAsFixed(3) ?? item['rag_score'].toString()) : '-'}',
                                  style: pw.TextStyle(font: boldFont, fontSize: 6.8, color: PdfColors.teal900),
                                ),
                                if (item['vector_score'] != null) ...[
                                  pw.Text(
                                    'S_vec: ${double.tryParse(item['vector_score'].toString())?.toStringAsFixed(2) ?? item['vector_score']} | B_lek: +${double.tryParse(item['bonus_leksikal']?.toString() ?? item['bonus_score']?.toString() ?? '0')?.toStringAsFixed(2) ?? '0'}',
                                    style: pw.TextStyle(font: font, fontSize: 5.2, color: PdfColors.grey700),
                                  ),
                                  pw.Text(
                                    'P_kat: -${double.tryParse(item['penalti_kategori']?.toString() ?? '0')?.toStringAsFixed(2) ?? '0'} | P_bntk: -${double.tryParse(item['penalti_bentuk']?.toString() ?? '0')?.toStringAsFixed(2) ?? '0'}',
                                    style: pw.TextStyle(
                                      font: font,
                                      fontSize: 5.2,
                                      color: (double.tryParse(item['penalti_kategori']?.toString() ?? '0') ?? 0) > 0 ? PdfColors.red800 : PdfColors.grey700,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          // Col 3: Porsi / Kalori
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(3),
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text('${item['weight_grams'] ?? (item['berat'] ?? 0)}g', style: pw.TextStyle(font: boldFont, fontSize: 6.5)),
                                pw.Text('${item['calories_kcal'] ?? (item['kalori'] ?? 0)} kkal', style: pw.TextStyle(font: font, fontSize: 6.0, color: PdfColors.grey800)),
                              ],
                            ),
                          ),
                          // Col 4: Makro (P/L/K)
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(3),
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text('Prot: ${item['protein_g'] ?? (item['protein'] ?? 0)}g', style: pw.TextStyle(font: font, fontSize: 5.8)),
                                pw.Text('Lemak: ${item['fat_g'] ?? (item['lemak'] ?? 0)}g', style: pw.TextStyle(font: font, fontSize: 5.8)),
                                pw.Text('Karbo: ${item['carbs_g'] ?? (item['karbohidrat'] ?? 0)}g', style: pw.TextStyle(font: font, fontSize: 5.8)),
                              ],
                            ),
                          ),
                          // Col 5: Mineral & Mikro
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(3),
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text('Fe: ${item['iron_mg'] ?? (item['zat_besi'] ?? 0)}mg | Ca: ${item['calcium_mg'] ?? (item['kalsium'] ?? 0)}mg', style: pw.TextStyle(font: font, fontSize: 5.5)),
                                pw.Text('Na: ${item['sodium_mg'] ?? (item['natrium'] ?? 0)}mg | K: ${item['potassium_mg'] ?? (item['kalium'] ?? 0)}mg', style: pw.TextStyle(font: font, fontSize: 5.5)),
                                pw.Text('P: ${item['phosphorus_mg'] ?? (item['fosfor'] ?? 0)}mg | Zn: ${item['zinc_mg'] ?? (item['seng'] ?? 0)}mg', style: pw.TextStyle(font: font, fontSize: 5.5)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
                pw.SizedBox(height: 5),

                // Metodologi Ilmiah & Formula Audit Box
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.teal50,
                    borderRadius: pw.BorderRadius.circular(4),
                    border: pw.Border.all(color: PdfColors.teal300, width: 0.5),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Landasan Metodologi Ilmiah & Formula Audit RAG (Two-Tier Heuristic Scoring):',
                        style: pw.TextStyle(font: boldFont, fontSize: 6.8, color: PdfColors.teal900),
                      ),
                      pw.SizedBox(height: 1.5),
                      pw.Text(
                        'Formula: S_final(q, c) = S_vector(q, c) + B_leksikal(q, c) - P_kategori(q, c) - P_bentuk(q, c)',
                        style: pw.TextStyle(font: boldFont, fontSize: 6.2, color: PdfColors.teal800),
                      ),
                      pw.Text(
                        '• Standar Nasional: 11 Kelompok Pangan Baku Kemenkes RI (Permenkes No. 41/2014 & Balitbangkes Kemenkes RI). P_kategori = -0.60 jika kandidat bertentangan secara biologis.\n'
                        '• Standar Internasional: FAO/INFOODS & Multi-Facet Food Ontology (Emara et al., 2022). P_bentuk = -0.20 jika faset pengolahan (segar vs olahan) tidak selaras.',
                        style: pw.TextStyle(font: font, fontSize: 5.6, color: PdfColors.blueGrey900),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }

  static pw.Widget _buildGrowthTable(List<Map<String, dynamic>> growth, pw.Font font, pw.Font boldFont) {
    if (growth.isEmpty) return pw.Text('Belum ada data pertumbuhan.', style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey));

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.orange50),
          children: [
            pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Tanggal', style: pw.TextStyle(font: boldFont, fontSize: 9))),
            pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('BB (kg)', style: pw.TextStyle(font: boldFont, fontSize: 9))),
            pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('TB (cm)', style: pw.TextStyle(font: boldFont, fontSize: 9))),
            pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('Status', style: pw.TextStyle(font: boldFont, fontSize: 9))),
          ],
        ),
        for (var record in growth)
          pw.TableRow(
            children: [
              pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(record['date'] ?? '-', style: pw.TextStyle(font: font, fontSize: 8))),
              pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${record['weight']}', style: pw.TextStyle(font: font, fontSize: 8))),
              pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text('${record['height']}', style: pw.TextStyle(font: font, fontSize: 8))),
              pw.Padding(padding: const pw.EdgeInsets.all(5), child: pw.Text(record['status'] ?? '-', style: pw.TextStyle(font: font, fontSize: 8))),
            ],
          ),
      ],
    );
  }
}
