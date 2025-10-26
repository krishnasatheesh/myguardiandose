import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'login_page.dart';
import 'schedule_doses_page.dart';
import 'health_status_page.dart';
import 'create_medical_record_page.dart';
import 'view_medical_records_page.dart';

class GuardianHomePage extends StatefulWidget {
  const GuardianHomePage({super.key});

  @override
  _GuardianHomePageState createState() => _GuardianHomePageState();
}

class _GuardianHomePageState extends State<GuardianHomePage> {
  final Color primaryColor = const Color(0xFF0A2E5B);
  final Color accentColor = const Color(0xFF1E88E5);
  final Color softBlue = const Color(0xFFE3F2FD);
  final Color iconColor = const Color(0xFF64B5F6);

  String _guardianName = 'Guardian';
  String _patientName = 'Patient';
  String? _patientCode;
  final String _quote = "Peace of mind, every dose.";
  Map<String, bool> _isExpanded = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red : Colors.green,
        ),
      );
    }
  }

  Future<void> _fetchUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      return;
    }

    try {
      final guardianDoc = await FirebaseFirestore.instance.collection('guardians').doc(user.uid).get();

      if (guardianDoc.exists && guardianDoc.data() != null) {
        final guardianData = guardianDoc.data()!;
        _guardianName = guardianData['name'] ?? 'Guardian';
        
        // Corrected line: Fetching 'patientUid' instead of 'patientCode'
        _patientCode = guardianData['patientUid'];

        if (_patientCode != null) {
          final patientDoc = await FirebaseFirestore.instance.collection('patients').doc(_patientCode).get();
          if (patientDoc.exists && patientDoc.data() != null) {
            _patientName = patientDoc.data()?['name'] ?? 'Patient';
          }
        }
      } else {
        // Fallback for missing guardian document
        _showSnackBar('Guardian profile not found.', isError: true);
      }
    } on FirebaseException catch (e) {
      _showSnackBar('Failed to load user data: ${e.message}', isError: true);
    } catch (e) {
      _showSnackBar('An unexpected error occurred: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _deleteMedication(BuildContext context, String medicationId) async {
    final bool confirmDelete = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Deletion'),
        content: const Text('Are you sure you want to delete this medication? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ) ?? false;

    if (confirmDelete) {
      try {
        if (_patientCode == null) {
          _showSnackBar('Error: Patient not linked.', isError: true);
          return;
        }
        await FirebaseFirestore.instance.collection('patients').doc(_patientCode).collection('medications').doc(medicationId).delete();
        _showSnackBar('Medication deleted successfully!');
      } on FirebaseException catch (e) {
        _showSnackBar('Failed to delete medication: ${e.message}', isError: true);
      } catch (e) {
        _showSnackBar('An unexpected error occurred: $e', isError: true);
      }
    }
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Confirm Logout"),
          content: const Text("Are you sure you want to log out?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                FirebaseAuth.instance.signOut();
                // Corrected line: Clear the entire navigation stack and go to the login page.
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                  (Route<dynamic> route) => false,
                );
              },
              child: const Text("Logout"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent, // Set to transparent to allow gradient
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF5FAFF), // Very pale blue, close to white
              Color(0xFFE3F2FD), // Matches softBlue for consistency
              Color(0xFFD1E9FF), // Slightly deeper blue for subtle gradient
            ],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: primaryColor,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Welcome, $_guardianName 👋",
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Managing care for $_patientName",
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: Colors.white70,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      "“$_quote”",
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Text(
                "Quick Actions",
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildActionButton(
                      context,
                      label: "Schedule Doses",
                      icon: Icons.calendar_today_rounded,
                      color: accentColor,
                      onTap: () {
                        if (_patientCode != null) {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (context) => ScheduleDosesPage(patientCode: _patientCode)),
                          );
                        } else {
                          _showSnackBar('Patient not linked. Cannot schedule doses.');
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildActionButton(
                      context,
                      label: "Current Health Status",
                      icon: Icons.monitor_heart_rounded,
                      color: accentColor,
                      onTap: () {
                        if (_patientCode != null) {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (context) => HealthStatusPage(patientCode: _patientCode)),
                          );
                        } else {
                          _showSnackBar('Patient not linked. Cannot view health status.');
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              Text(
                "Patient's Medication Schedule",
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 16),
              _buildMedicationList(),
              const SizedBox(height: 32),
              Text(
                "Medical Records",
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 16),
              Column(
                children: [
                  _buildListButton(
                    context,
                    label: "Create Medical Record",
                    icon: Icons.add_circle_outline,
                    onTap: () {
                      if (_patientCode != null) {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => CreateMedicalRecordPage(patientCode: _patientCode)),
                        );
                      } else {
                        _showSnackBar('Patient not linked. Cannot create medical record.');
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildListButton(
                    context,
                    label: "View Medical Records",
                    icon: Icons.description_outlined,
                    onTap: () {
                      if (_patientCode != null) {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => ViewMedicalRecordsPage(patientCode: _patientCode)),
                        );
                      } else {
                        _showSnackBar('Patient not linked. Cannot view medical records.');
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        title: const Text(
          "My Guardian Dose",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: primaryColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () => _confirmLogout(context),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicationList() {
    if (_patientCode == null) {
      return Center(
        child: Text(
          'Patient not linked. No medications to display.',
          style: GoogleFonts.poppins(),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('patients').doc(_patientCode).collection('medications').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(child: Text('No medications scheduled for the patient.', style: GoogleFonts.poppins()));
        }

        final medications = snapshot.data!.docs;
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: medications.length,
          itemBuilder: (context, index) {
            final medication = medications[index];
            final medicationData = medication.data() as Map<String, dynamic>;
            final hasTaken = medicationData['doseTaken'] ?? false;
            final isExpanded = _isExpanded[medication.id] ?? false;
            return _buildMedicationCard(medication, medicationData, hasTaken, isExpanded);
          },
        );
      },
    );
  }

  Widget _buildMedicationCard(QueryDocumentSnapshot medication, Map<String, dynamic> data, bool hasTaken, bool isExpanded) {
    final String? pillColorString = data['pillColor'];
    final String validHex = pillColorString != null && !pillColorString.startsWith('0x') ? '0x$pillColorString' : pillColorString ?? '0xFF1E88E5';
    final Color pillColor = Color(int.parse(validHex)).withOpacity(1.0);

    return Card(
      elevation: 4,
      color: hasTaken ? Colors.green.shade50 : softBlue,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          setState(() {
            _isExpanded[medication.id] = !isExpanded;
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.medical_services_outlined, color: hasTaken ? Colors.green : accentColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      data['pillName'] ?? 'N/A',
                      style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: primaryColor),
                    ),
                  ),
                  Text(
                    data['scheduledTime'] ?? 'N/A',
                    style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey[600]),
                  ),
                ],
              ),
              if (isExpanded) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text('Dosage:', style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey[700])),
                    const SizedBox(width: 8),
                    Text(data['dosage'] ?? 'N/A', style: GoogleFonts.poppins(fontSize: 14, color: primaryColor)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text('Pill Color:', style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey[700])),
                    const SizedBox(width: 8),
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: pillColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: primaryColor, width: 2),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: () => _deleteMedication(context, medication.id),
                    icon: const Icon(Icons.delete_forever, size: 20, color: Colors.white),
                    label: Text('Delete Medication', style: GoogleFonts.poppins(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade700,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, {required String label, required IconData icon, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 140,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: softBlue,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 48, color: iconColor),
            const SizedBox(height: 12),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListButton(BuildContext context, {required String label, required IconData icon, required VoidCallback onTap}) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(icon, color: accentColor, size: 30),
        title: Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: primaryColor,
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}