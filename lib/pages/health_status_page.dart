import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class HealthStatusPage extends StatelessWidget {
  final String? patientCode;

  const HealthStatusPage({super.key, required this.patientCode});

  @override
  Widget build(BuildContext context) {
    // Define the color variables here to make them accessible within this widget's scope
    final Color primaryColor = const Color(0xFF0A2E5B);
    final Color accentColor = const Color(0xFF1E88E5);
    final Color softBlue = const Color(0xFFE3F2FD);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          "Patient's Health Status",
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: primaryColor,
      ),
      body: patientCode == null
          ? const Center(child: Text('Patient not linked.'))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('patients')
                  .doc(patientCode)
                  .collection('health_checkins')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text('No health check-ins logged yet.', style: GoogleFonts.poppins()));
                }

                final checkins = snapshot.data!.docs;

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: checkins.length,
                  itemBuilder: (context, index) {
                    final data = checkins[index].data() as Map<String, dynamic>;
                    final timestamp = data['timestamp'] as Timestamp;
                    final formattedDate = DateFormat('MMMM d, yyyy').format(timestamp.toDate());
                    final formattedTime = DateFormat('h:mm a').format(timestamp.toDate());

                    return Card(
                      elevation: 4,
                      color: softBlue,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  formattedDate,
                                  style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: primaryColor),
                                ),
                                Text(
                                  formattedTime,
                                  style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[600]),
                                ),
                              ],
                            ),
                            const Divider(height: 16, thickness: 1),
                            _buildStatusRow(Icons.mood_outlined, 'Mood', data['moodRating'], primaryColor, accentColor),
                            _buildStatusRow(Icons.bolt_outlined, 'Energy', data['energyRating'], primaryColor, accentColor),
                            _buildStatusRow(Icons.healing_outlined, 'Pain', data['painRating'], primaryColor, accentColor),
                            if (data['wellbeingNotes'] != null && data['wellbeingNotes'].isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Text(
                                  'Notes: ${data['wellbeingNotes']}',
                                  style: GoogleFonts.poppins(fontSize: 14, fontStyle: FontStyle.italic, color: Colors.grey[700]),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }

  Widget _buildStatusRow(IconData icon, String label, dynamic value, Color primaryColor, Color accentColor) {
    String displayValue = value.toString();
    if (value is double) {
      displayValue = value.toInt().toString();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: accentColor, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500, color: primaryColor),
            ),
          ),
          Text(
            displayValue,
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[800]),
          ),
        ],
      ),
    );
  }
}