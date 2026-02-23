import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ReceiptScreen extends StatelessWidget {
  final String receiptId;
  final String donorName;
  final String schoolName;
  final String needTitle;
  final int amount;
  final String type;
  final dynamic createdAt;

  const ReceiptScreen({
    super.key,
    required this.receiptId,
    required this.donorName,
    required this.schoolName,
    required this.needTitle,
    required this.amount,
    required this.type,
    this.createdAt,
  });

  String get date {
    if (createdAt is Timestamp) {
      final d = createdAt.toDate();
      return "${d.day}/${d.month}/${d.year}";
    }
    return "";
  }

  Future<pw.Document> buildPdf() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (context) => pw.Padding(
          padding: const pw.EdgeInsets.all(24),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                "BridgeSchools Receipt",
                style: pw.TextStyle(fontSize: 18),
              ),
              pw.SizedBox(height: 20),
              pw.Text("Receipt ID: $receiptId"),
              pw.Text("Donor: $donorName"),
              pw.Text("School: $schoolName"),
              pw.Text("Purpose: $needTitle"),
              pw.Text("Amount: ₹$amount"),
              pw.Text("Type: $type"),
              pw.Text("Date: $date"),
            ],
          ),
        ),
      ),
    );

    return pdf;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(title: const Text("Receipt")),

      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(receiptId),
                    Text("Donor: $donorName"),
                    Text("School: $schoolName"),
                    Text("Amount: ₹$amount"),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            ElevatedButton.icon(
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text("Save as PDF"),
              onPressed: () async {
                final pdf = await buildPdf();
                await Printing.sharePdf(
                  bytes: await pdf.save(),
                  filename: "$receiptId.pdf",
                );
              },
            ),

            const SizedBox(height: 10),

            ElevatedButton.icon(
              icon: const Icon(Icons.print),
              label: const Text("Print Receipt"),
              onPressed: () async {
                final pdf = await buildPdf();
                await Printing.layoutPdf(
                  onLayout: (format) async => pdf.save(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
