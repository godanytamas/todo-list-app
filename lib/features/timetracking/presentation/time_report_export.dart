import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/config/app_links.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/time_entry.dart';
import 'duration_format.dart';
import '../../../core/theme/app_font_sizes.dart';

/// A havi kimutatás exportja (Pro funkció): táblázat a vágólapra, CSV és
/// PDF fájl. Mindhárom ugyanazokat a sorokat adja.
class TimeReportExport {
  TimeReportExport({
    required this.report,
    required this.l10n,
    required this.projectName,
    required this.personName,
  });

  final MonthlyTimeReport report;
  final AppLocalizations l10n;
  final String Function(String) projectName;
  final String Function(String) personName;

  /// A nyelv tizedesvesszőt használ-e (magyarul igen: az „1.5”-öt a
  /// táblázatkezelő dátumnak venné).
  bool get _comma =>
      NumberFormat.decimalPattern(l10n.localeName).symbols.DECIMAL_SEP == ',';

  String _hours(int minutes) {
    final h = decimalHours(minutes);
    return _comma ? h.replaceAll('.', ',') : h;
  }

  List<String> get header => [
    l10n.timeDay,
    l10n.timeColProject,
    l10n.timeColTask,
    l10n.timeColPerson,
    l10n.timeColHours,
    l10n.timeColNote,
    l10n.timeColLink,
  ];

  List<List<String>> get rows => [
    for (final e in report.entries.reversed)
      [
        TimeEntry.dayKey(e.entry.day),
        projectName(e.projectId),
        e.taskTitle,
        personName(e.entry.uid),
        _hours(e.entry.minutes),
        e.entry.note,
        taskWebUrl(e.taskId),
      ],
  ];

  List<String> get totalRow => [
    '',
    '',
    '',
    l10n.timeReportTotal,
    _hours(report.totalMinutes),
    '',
    '',
  ];

  /// Tabulátorral tagolt szöveg (táblázatkezelőbe illeszthető).
  String tsv() {
    String cell(String s) => s.replaceAll(RegExp(r'[\t\r\n]+'), ' ');
    return [
      header,
      ...rows,
      totalRow,
    ].map((r) => r.map(cell).join('\t')).join('\n');
  }

  /// CSV (UTF-8, BOM-mal, hogy az Excel is jól olvassa). Tizedesvesszős
  /// nyelven pontosvessző a mezőelválasztó.
  Uint8List csv() {
    final sep = _comma ? ';' : ',';
    String cell(String s) {
      final v = s.replaceAll(RegExp(r'[\r\n]+'), ' ');
      return v.contains(sep) || v.contains('"')
          ? '"${v.replaceAll('"', '""')}"'
          : v;
    }

    final text = [
      header,
      ...rows,
      totalRow,
    ].map((r) => r.map(cell).join(sep)).join('\r\n');
    return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(text)]);
  }

  /// PDF (fekvő A4), az app betűtípusával (ékezetek miatt).
  Future<Uint8List> pdf() async {
    final regular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Poppins-Regular.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Poppins-SemiBold.ttf'),
    );
    final brand = PdfColor.fromInt(AppColors.brand.toARGB32());
    final month = DateFormat.yMMMM(l10n.localeName).format(report.month);
    // A link oszlop PDF-ben nem kell (túl széles).
    List<String> trim(List<String> r) => r.sublist(0, 6);
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        header: (_) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 12),
          child: pw.Text(
            '${l10n.navTimeReport} – $month',
            style: pw.TextStyle(
              font: bold,
              fontSize: AppFontSizes.pdfTitle,
              color: brand,
            ),
          ),
        ),
        footer: (ctx) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            '${ctx.pageNumber} / ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: AppFontSizes.pdfFooter),
          ),
        ),
        build: (_) => [
          pw.TableHelper.fromTextArray(
            headers: trim(header),
            data: [...rows.map(trim), trim(totalRow)],
            headerStyle: pw.TextStyle(
              font: bold,
              fontSize: AppFontSizes.pdfTable,
              color: PdfColors.white,
            ),
            headerDecoration: pw.BoxDecoration(color: brand),
            cellStyle: const pw.TextStyle(fontSize: AppFontSizes.pdfTable),
            cellAlignments: {4: pw.Alignment.centerRight},
            border: const pw.TableBorder(
              horizontalInside: pw.BorderSide(
                color: PdfColors.grey300,
                width: 0.5,
              ),
            ),
            columnWidths: {
              0: const pw.FixedColumnWidth(62),
              1: const pw.FlexColumnWidth(2),
              2: const pw.FlexColumnWidth(3),
              3: const pw.FlexColumnWidth(2),
              4: const pw.FixedColumnWidth(48),
              5: const pw.FlexColumnWidth(3),
            },
          ),
        ],
      ),
    );
    return doc.save();
  }

  String get _baseName {
    final m = report.month;
    return 'idokimutatas-${m.year}-${m.month.toString().padLeft(2, '0')}';
  }

  /// Mentés fájlba (asztali gépen mentési ablak, weben letöltés, telefonon
  /// a rendszer mentési lapja). Igaz, ha elmentette.
  Future<bool> save({required bool asPdf}) async {
    final bytes = asPdf ? await pdf() : csv();
    final uri = await FilePicker.saveFile(
      fileName: '$_baseName.${asPdf ? 'pdf' : 'csv'}',
      bytes: bytes,
      mimeType: asPdf ? 'application/pdf' : 'text/csv',
      dialogTitle: l10n.timeReportExport,
    );
    return uri != null;
  }
}
