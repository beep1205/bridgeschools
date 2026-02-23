import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NeedDetailsScreen extends StatelessWidget {
  final DocumentSnapshot need;

  const NeedDetailsScreen({super.key, required this.need});

  int _safeInt(dynamic val) {
    if (val == null) return 0;
    if (val is int) return val;
    return int.tryParse(val.toString()) ?? 0;
  }

  // 🔥 SAFE DONOR NAME
  Future<String> _getDonorName(Map<String, dynamic> donation) async {
    // NEW DONATIONS
    if (donation.containsKey('donorName')) {
      return donation['donorName'] ?? "Anonymous Donor";
    }

    // OLD DONATIONS (fallback)
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(donation['donorId'])
          .get();

      return userDoc.data()?['name'] ?? "Anonymous Donor";
    } catch (_) {
      return "Anonymous Donor";
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = need.data() as Map<String, dynamic>? ?? {};

    int collected = _safeInt(data['collectedAmount']);
    int target = _safeInt(data['targetAmount']);
    int remaining = (target - collected).clamp(0, 9999999);
    bool completed = target > 0 && collected >= target;

    double progress = target == 0 ? 0 : collected / target;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(title: const Text("Need Details")),

      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              data['title'] ?? "Untitled Need",
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),
            Text(data['description'] ?? ''),

            const SizedBox(height: 20),

            LinearProgressIndicator(
              value: progress.clamp(0, 1),
              minHeight: 10,
              backgroundColor: Colors.grey.shade300,
              color: completed ? Colors.green : const Color(0xFFF97316),
            ),

            const SizedBox(height: 8),

            Text(
              completed
                  ? "Fully funded 🎉"
                  : "₹$collected raised of ₹$target (₹$remaining remaining)",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: completed ? Colors.green : Colors.black,
              ),
            ),

            const SizedBox(height: 30),

            const Text(
              "Supporters ❤️",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('donations')
                    .where('needId', isEqualTo: need.id)
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Text("Error loading supporters");
                  }

                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.data!.docs.isEmpty) {
                    return const Text(
                      "No supporters yet.\nYour community will show up 💛",
                    );
                  }

                  return ListView(
                    children: snapshot.data!.docs.map((doc) {
                      final d = doc.data() as Map<String, dynamic>? ?? {};

                      return FutureBuilder<String>(
                        future: _getDonorName(d),
                        builder: (context, nameSnap) {
                          final donorName = nameSnap.data ?? "Loading donor...";

                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            child: ListTile(
                              leading: const Icon(
                                Icons.favorite,
                                color: Colors.red,
                              ),
                              title: Text(donorName),
                              subtitle: Text(
                                "₹${d['amount'] ?? 0} contributed",
                              ),
                            ),
                          );
                        },
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
