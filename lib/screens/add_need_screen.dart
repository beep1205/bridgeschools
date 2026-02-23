import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddNeedScreen extends StatefulWidget {
  const AddNeedScreen({super.key});

  @override
  State<AddNeedScreen> createState() => _AddNeedScreenState();
}

class _AddNeedScreenState extends State<AddNeedScreen> {
  final TextEditingController titleController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController quantityController = TextEditingController();

  String category = 'Books';
  bool isLoading = false;

  Future<void> addNeed() async {
    if (titleController.text.trim().isEmpty ||
        descriptionController.text.trim().isEmpty ||
        quantityController.text.trim().isEmpty) {
      _showError("Please fill all fields");
      return;
    }

    int? targetAmount = int.tryParse(quantityController.text.trim());
    if (targetAmount == null || targetAmount <= 0) {
      _showError("Enter a valid amount");
      return;
    }

    setState(() => isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser!;

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = userDoc.data() as Map<String, dynamic>? ?? {};

      // ✅ SAFE SCHOOL NAME
      final schoolName = data['schoolName'] ?? "Unknown School";

      await FirebaseFirestore.instance.collection('needs').add({
        // ================= BASIC DATA =================
        'title': titleController.text.trim(),
        'description': descriptionController.text.trim(),
        'quantity': targetAmount,
        'category': category,
        'schoolId': user.uid,
        'schoolName': schoolName,
        'createdAt': Timestamp.now(),

        // ================= DONATION SYSTEM =================
        'targetAmount': targetAmount,
        'collectedAmount': 0,
        'deadline': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 30)),
        ),
        'status': 'open',
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF16A34A),
          content: Text("Need shared successfully 🌱"),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      _showError("Failed to post need. Try again.");
    }

    setState(() => isLoading = false);
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(backgroundColor: const Color(0xFFB91C1C), content: Text(msg)),
    );
  }

  Widget _buildCategoryChip(String value) {
    final bool selected = category == value;

    return ChoiceChip(
      label: Text(value),
      selected: selected,
      selectedColor: const Color(0xFFF97316),
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.black,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) => setState(() => category = value),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(title: const Text("Post a New Need")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Tell us what your students need!",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              "Your request will be visible to donors who want to help.",
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 30),

            // TITLE
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: "Need Title",
                prefixIcon: Icon(Icons.title, color: Color(0xFFF97316)),
              ),
            ),
            const SizedBox(height: 18),

            // DESCRIPTION
            TextField(
              controller: descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: "Need Description",
                prefixIcon: Icon(
                  Icons.description_outlined,
                  color: Color(0xFFF97316),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // TARGET AMOUNT
            TextField(
              controller: quantityController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Target Amount",
                prefixIcon: Icon(
                  Icons.currency_rupee,
                  color: Color(0xFFF97316),
                ),
              ),
            ),
            const SizedBox(height: 25),

            const Text(
              "Category",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            Wrap(
              spacing: 10,
              children: [
                _buildCategoryChip('Books'),
                _buildCategoryChip('Uniforms'),
                _buildCategoryChip('Funds'),
                _buildCategoryChip('Stationery'),
              ],
            ),
            const SizedBox(height: 35),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isLoading ? null : addNeed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF97316),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        "Share With Community",
                        style: TextStyle(fontSize: 16),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
