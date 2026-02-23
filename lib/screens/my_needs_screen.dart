import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MyNeedsScreen extends StatelessWidget {
  const MyNeedsScreen({super.key});

  // ================= DELETE NEED =================
  Future<void> deleteNeed(String id) async {
    await FirebaseFirestore.instance.collection('needs').doc(id).delete();
  }

  // ================= SAFE INT =================
  int _safeInt(dynamic val) {
    if (val == null) return 0;
    if (val is int) return val;
    return int.tryParse(val.toString()) ?? 0;
  }

  // ================= CONTRIBUTORS WIDGET =================
  Widget _contributors(String needId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('donations')
          .where('needId', isEqualTo: needId)
          .snapshots(), // ✅ no orderBy = no index required
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(8),
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return const Text(
            "Error loading supporters",
            style: TextStyle(color: Colors.red),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return const Text(
            "No supporters yet 🌱",
            style: TextStyle(color: Colors.grey),
          );
        }

        // ✅ Sort locally (no Firestore index needed)
        docs.sort((a, b) {
          final ta = (a.data() as Map)['createdAt'] as Timestamp?;
          final tb = (b.data() as Map)['createdAt'] as Timestamp?;
          return (tb?.millisecondsSinceEpoch ?? 0).compareTo(
            ta?.millisecondsSinceEpoch ?? 0,
          );
        });

        return Column(
          children: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;

            return ListTile(
              dense: true,
              leading: const Icon(Icons.favorite, color: Color(0xFFF97316)),
              title: Text(data['schoolName'] ?? "Anonymous"),
              subtitle: Text("Donated ₹${data['amount'] ?? 0}"),
            );
          }).toList(),
        );
      },
    );
  }

  // ================= NEED CARD =================
  Widget _needCard(BuildContext context, DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    final collected = _safeInt(data['collectedAmount']);
    final target = _safeInt(data['targetAmount']);

    final completed = target > 0 && collected >= target;
    final progress = target > 0
        ? (collected / target).clamp(0.0, 1.0).toDouble()
        : 0.0;

    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.all(16),
        childrenPadding: const EdgeInsets.symmetric(horizontal: 16),
        title: Text(
          data['title'] ?? 'Untitled Need',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(data['description'] ?? ''),

        trailing: IconButton(
          icon: const Icon(Icons.delete, color: Colors.red),
          onPressed: () async {
            await deleteNeed(doc.id);
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Need removed')));
          },
        ),

        children: [
          const SizedBox(height: 10),

          // ================= PROGRESS BAR =================
          if (target > 0) ...[
            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.grey.shade300,
              color: completed ? Colors.green : const Color(0xFFF97316),
            ),
            const SizedBox(height: 6),
            Text(
              completed ? "Fully funded 🎉" : "₹$collected raised of ₹$target",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: completed ? Colors.green : const Color(0xFFF97316),
              ),
            ),
          ] else
            const Text(
              "Funding target not set",
              style: TextStyle(color: Colors.grey),
            ),

          const SizedBox(height: 14),

          // ================= CONTRIBUTORS =================
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "Supporters 💛",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 6),

          _contributors(doc.id),

          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // ================= MAIN UI =================
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('My Needs')),

      body: Container(
        color: const Color(0xFFFFF8E7),
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('needs')
              .where('schoolId', isEqualTo: uid)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return const Center(child: Text("Error loading needs"));
            }

            final docs = snapshot.data?.docs ?? [];

            if (docs.isEmpty) {
              return const Center(
                child: Text(
                  "No needs posted yet",
                  style: TextStyle(color: Colors.grey),
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: docs.map((doc) => _needCard(context, doc)).toList(),
            );
          },
        ),
      ),
    );
  }
}
