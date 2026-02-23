import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'donate_screen.dart';

class ViewNeedsScreen extends StatelessWidget {
  const ViewNeedsScreen({super.key});

  // ================= SAFE INT =================
  int _safeInt(dynamic val) {
    if (val == null) return 0;
    if (val is int) return val;
    return int.tryParse(val.toString()) ?? 0;
  }

  // ✅ UPDATED: ADMIN APPROVAL CHECK
  Future<bool> isSchoolApproved(String schoolId) async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(schoolId)
        .get();

    final data = doc.data();
    if (data == null) return false;

    return data['adminApproved'] == true;
  }

  // ================= NEED CARD =================
  Widget _needCard(BuildContext context, DocumentSnapshot needDoc) {
    final data = needDoc.data() as Map<String, dynamic>? ?? {};

    int collected = _safeInt(data['collectedAmount']);
    int target = _safeInt(data['targetAmount']);

    bool completed = target > 0 && collected >= target;
    int remaining = (target - collected).clamp(0, 999999999);

    return InkWell(
      onTap: completed || target == 0
          ? null
          : () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => DonateScreen(need: needDoc)),
              );
            },
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 10),
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // TITLE + BADGE
              Row(
                children: [
                  Expanded(
                    child: Text(
                      data['title'] ?? 'Untitled Need',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (completed)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        "Completed 🎉",
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 6),

              Text(data['description'] ?? ''),

              const SizedBox(height: 8),

              Text("Category: ${data['category'] ?? '-'}"),

              const SizedBox(height: 10),

              // PROGRESS BAR
              if (target > 0)
                LinearProgressIndicator(
                  value: (collected / target).clamp(0, 1),
                  minHeight: 8,
                  backgroundColor: Colors.grey.shade300,
                  color: completed ? Colors.green : const Color(0xFFF97316),
                ),

              const SizedBox(height: 6),

              Text(
                target == 0
                    ? "Funding target not set"
                    : completed
                    ? "Fully funded!"
                    : "Remaining: ₹$remaining",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: completed ? Colors.green : const Color(0xFFF97316),
                ),
              ),

              const SizedBox(height: 6),

              Text(
                data['schoolName'] ?? '',
                style: const TextStyle(
                  color: Color(0xFF16A34A),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(title: const Text('Explore School Needs')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('needs')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text("Error loading needs"));
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.data!.docs.isEmpty) {
              return const Center(child: Text("No needs available"));
            }

            return ListView(
              children: snapshot.data!.docs.map((needDoc) {
                final map = needDoc.data() as Map<String, dynamic>? ?? {};
                final schoolId = map['schoolId'];

                if (schoolId == null) return const SizedBox.shrink();

                return FutureBuilder<bool>(
                  future: isSchoolApproved(schoolId),
                  builder: (context, schoolSnapshot) {
                    if (!schoolSnapshot.hasData ||
                        schoolSnapshot.data == false) {
                      return const SizedBox.shrink();
                    }
                    return _needCard(context, needDoc);
                  },
                );
              }).toList(),
            );
          },
        ),
      ),
    );
  }
}
