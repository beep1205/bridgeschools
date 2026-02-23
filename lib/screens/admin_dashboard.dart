import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  // ================= LOGOUT =================
  void logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  // ================= APPROVE SCHOOL =================
  Future<void> approveSchool(String id) async {
    await FirebaseFirestore.instance.collection('users').doc(id).update({
      'adminApproved': true,
      'status': 'approved',
    });
  }

  // ================= DELETE SCHOOL + NEEDS =================
  Future<void> deleteSchool(String id) async {
    final snap = await FirebaseFirestore.instance
        .collection('needs')
        .where('schoolId', isEqualTo: id)
        .get();

    for (var doc in snap.docs) {
      await doc.reference.delete();
    }

    await FirebaseFirestore.instance.collection('users').doc(id).delete();
  }

  // ================= SAFE FIELD GETTER =================
  String _safe(Map data, List<String> keys, [String fallback = "-"]) {
    for (final k in keys) {
      if (data[k] != null && data[k].toString().isNotEmpty) {
        return data[k].toString();
      }
    }
    return fallback;
  }

  // ================= SCHOOL CARD =================
  Widget _schoolCard(
    BuildContext context,
    DocumentSnapshot doc, {
    required bool isPending,
  }) {
    final data = doc.data() as Map<String, dynamic>;

    final schoolName = _safe(data, ['schoolName', 'name'], "Unnamed School");
    final contact = _safe(data, ['contactPerson', 'contact', 'name']);
    final phone = _safe(data, ['phone']);
    final email = _safe(data, ['email']);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: isPending
                  ? const Color(0xFFF97316).withOpacity(0.15)
                  : const Color(0xFF16A34A).withOpacity(0.15),
              child: Icon(
                Icons.school,
                color: isPending
                    ? const Color(0xFFF97316)
                    : const Color(0xFF16A34A),
              ),
            ),
            const SizedBox(width: 16),

            // SCHOOL INFO
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    schoolName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text("Contact: $contact"),
                  Text("Phone: $phone"),
                  Text(email, style: const TextStyle(color: Colors.grey)),
                ],
              ),
            ),

            // APPROVE BUTTON
            if (isPending)
              ElevatedButton(
                onPressed: () => approveSchool(doc.id),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                ),
                child: const Text("Approve"),
              ),

            const SizedBox(width: 6),

            // DELETE BUTTON
            IconButton(
              icon: const Icon(Icons.delete, color: Color(0xFFB91C1C)),
              onPressed: () => deleteSchool(doc.id),
            ),
          ],
        ),
      ),
    );
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => logout(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .where('role', isEqualTo: 'school')
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final docs = snapshot.data!.docs;

            final pending = docs.where((d) {
              final data = d.data() as Map<String, dynamic>;
              return data['adminApproved'] != true;
            }).toList();

            final approved = docs.where((d) {
              final data = d.data() as Map<String, dynamic>;
              return data['adminApproved'] == true;
            }).toList();

            return ListView(
              children: [
                const Text(
                  "Admin Dashboard",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 30),

                // ================= PENDING =================
                const Text(
                  "Pending School Requests",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                if (pending.isEmpty) const Text("No pending schools"),
                ...pending.map(
                  (doc) => _schoolCard(context, doc, isPending: true),
                ),

                const SizedBox(height: 30),

                // ================= APPROVED =================
                const Text(
                  "Approved School Partners",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                if (approved.isEmpty) const Text("No approved schools"),
                ...approved.map(
                  (doc) => _schoolCard(context, doc, isPending: false),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
