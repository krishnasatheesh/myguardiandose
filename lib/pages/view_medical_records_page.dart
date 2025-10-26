import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class ViewMedicalRecordsPage extends StatelessWidget {
  final String? patientCode;

  const ViewMedicalRecordsPage({super.key, required this.patientCode});

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = const Color(0xFF0A2E5B);
    final Color softBlue = const Color(0xFFE3F2FD);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          "Medical Records",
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
                  .collection('medical_records')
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
                  return Center(child: Text('No medical records found.', style: GoogleFonts.poppins()));
                }

                final records = snapshot.data!.docs;

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: records.length,
                  itemBuilder: (context, index) {
                    final record = records[index].data() as Map<String, dynamic>;
                    final recordDate = record['recordDate'] as Timestamp?;
                    final formattedDate = recordDate != null
                        ? DateFormat('MMMM d, yyyy').format(recordDate.toDate())
                        : 'N/A';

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
                            Text(
                              record['title'] ?? 'Record',
                              style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: primaryColor),
                            ),
                            const Divider(height: 16, thickness: 1),
                            _buildInfoRow('Diagnosis', record['diagnosis']),
                            _buildInfoRow('Doctor', record['doctorName']),
                            _buildInfoRow('Date', formattedDate),
                            if (record['notes'] != null && record['notes'].isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Text(
                                  'Notes: ${record['notes']}',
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

  Widget _buildInfoRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            '$label:',
            style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey[700]),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value ?? 'N/A',
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.black),
            ),
          ),
        ],
      ),
    );
  }
}