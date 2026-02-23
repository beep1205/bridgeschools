import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DonateScreen extends StatefulWidget {
  final DocumentSnapshot need;

  const DonateScreen({super.key, required this.need});

  @override
  State<DonateScreen> createState() => _DonateScreenState();
}

class _DonateScreenState extends State<DonateScreen> {
  String type = "partial";
  final amountController = TextEditingController();

  // 🆕 NEW FIELDS
  final donorNameController = TextEditingController();
  final donorPhoneController = TextEditingController();
  final donorAddressController = TextEditingController();

  bool isLoading = false;

  late Map<String, dynamic> data;
  int collected = 0;
  int target = 0;
  int remaining = 0;

  @override
  void initState() {
    super.initState();
    data = widget.need.data() as Map<String, dynamic>;
    collected = data['collectedAmount'] ?? 0;
    target = data['targetAmount'] ?? 0;
    remaining = (target - collected).clamp(0, 999999);
  }

  Future<void> donate() async {
    if (amountController.text.isEmpty ||
        donorNameController.text.isEmpty ||
        donorPhoneController.text.isEmpty) {
      _error("Fill all required fields");
      return;
    }

    final amount = int.tryParse(amountController.text) ?? 0;
    if (amount <= 0) return _error("Invalid amount");
    if (amount > remaining) return _error("Max allowed ₹$remaining");

    setState(() => isLoading = true);

    final uid = FirebaseAuth.instance.currentUser!.uid;
    final receiptId =
        "REC-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}";

    try {
      // Update need progress
      await FirebaseFirestore.instance
          .collection('needs')
          .doc(widget.need.id)
          .update({'collectedAmount': collected + amount});

      // Save donation
      await FirebaseFirestore.instance.collection('donations').add({
        'receiptId': receiptId,
        'donorId': uid,
        'donorName': donorNameController.text.trim(),
        'donorPhone': donorPhoneController.text.trim(),
        'donorAddress': donorAddressController.text.trim(),
        'schoolName': data['schoolName'],
        'needTitle': data['title'],
        'amount': amount,
        'type': type,
        'createdAt': Timestamp.now(),
      });

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      _error("Donation failed");
    }

    setState(() => isLoading = false);
  }

  void _error(String msg) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(backgroundColor: Colors.red, content: Text(msg)));
  }

  Widget field(
    TextEditingController c,
    String label, {
    int lines = 1,
    bool number = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        maxLines: lines,
        keyboardType: number ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(title: const Text("Donate")),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(data['title'], style: const TextStyle(fontSize: 18)),

            const SizedBox(height: 20),

            field(donorNameController, "Your Name *"),
            field(donorPhoneController, "Phone Number *", number: true),
            field(donorAddressController, "Address", lines: 2),

            const Divider(),

            DropdownButtonFormField<String>(
              value: type,
              items: const [
                DropdownMenuItem(value: "partial", child: Text("Partial")),
                DropdownMenuItem(value: "full", child: Text("Full")),
              ],
              onChanged: (v) => setState(() => type = v!),
            ),

            const SizedBox(height: 12),
            field(amountController, "Amount", number: true),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: isLoading ? null : donate,
              child: const Text("Confirm Donation"),
            ),
          ],
        ),
      ),
    );
  }
}
