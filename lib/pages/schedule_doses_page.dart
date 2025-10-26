import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/notification_service.dart';

class ScheduleDosesPage extends StatefulWidget {
  final String? patientCode;

  const ScheduleDosesPage({super.key, required this.patientCode});

  @override
  _ScheduleDosesPageState createState() => _ScheduleDosesPageState();
}

class _ScheduleDosesPageState extends State<ScheduleDosesPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _pillNameController = TextEditingController();
  final TextEditingController _dosageController = TextEditingController();
  TimeOfDay _scheduledTime = TimeOfDay.now();
  Color _selectedColor = const Color(0xFF1E88E5);
  bool _isLoading = false;

  final Color primaryColor = const Color(0xFF0A2E5B);
  final Color accentColor = const Color(0xFF1E88E5);
  final Color softBlue = const Color(0xFFE3F2FD);

  @override
  void dispose() {
    _pillNameController.dispose();
    _dosageController.dispose();
    super.dispose();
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

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _scheduledTime,
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: ColorScheme.light(
              primary: primaryColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: primaryColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _scheduledTime) {
      setState(() {
        _scheduledTime = picked;
      });
    }
  }

  Future<void> _scheduleDose() async {
    if (_formKey.currentState!.validate()) {
      if (widget.patientCode == null) {
        _showSnackBar('Error: Patient not linked.', isError: true);
        return;
      }

      setState(() {
        _isLoading = true;
      });

      try {
        final String hexColor = '0x' + _selectedColor.value.toRadixString(16).padLeft(8, '0');

        final medicationRef = await FirebaseFirestore.instance
            .collection('patients')
            .doc(widget.patientCode)
            .collection('medications')
            .add({
          'pillName': _pillNameController.text.trim(),
          'dosage': _dosageController.text.trim(),
          'scheduledTime': _scheduledTime.format(context),
          'pillColor': hexColor,
          'doseTaken': false,
          'takenAt': null,
          'timestamp': Timestamp.now(),
        });

        final notificationService = NotificationService();
        final now = DateTime.now();
        final scheduledDateTime = DateTime(
          now.year,
          now.month,
          now.day,
          _scheduledTime.hour,
          _scheduledTime.minute,
        );

        final DateTime finalScheduledTime =
            scheduledDateTime.isBefore(now) ? scheduledDateTime.add(const Duration(days: 1)) : scheduledDateTime;

        await notificationService.showScheduledNotification(
          id: medicationRef.id.hashCode,
          title: 'Take ${_pillNameController.text.trim()}',
          body: 'Dosage: ${_dosageController.text.trim()}',
          payload: medicationRef.id,
          scheduledTime: finalScheduledTime,
        );

        _showSnackBar('Medication scheduled successfully!');

        if (mounted) {
          Navigator.of(context).pop();
        }
      } on FirebaseException catch (e) {
        _showSnackBar('Failed to schedule medication: ${e.message}', isError: true);
      } on Exception catch (e) {
        _showSnackBar('An unexpected error occurred: $e', isError: true);
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          "Schedule a Dose",
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: primaryColor,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Pill Information",
                style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: primaryColor),
              ),
              const SizedBox(height: 16),
              _buildTextFormField(
                _pillNameController,
                'Pill Name',
                Icons.medical_services_outlined,
                (value) => value!.isEmpty ? 'Please enter the pill name.' : null,
              ),
              const SizedBox(height: 16),
              _buildTextFormField(
                _dosageController,
                'Dosage (e.g., 500 mg, 1 tablet)',
                Icons.local_pharmacy_outlined,
                (value) => value!.isEmpty ? 'Please enter the dosage.' : null,
              ),
              const SizedBox(height: 32),
              Text(
                "Scheduling",
                style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: primaryColor),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Icon(Icons.access_time_filled, color: accentColor),
                title: Text(
                  'Scheduled Time',
                  style: GoogleFonts.poppins(fontSize: 16, color: primaryColor),
                ),
                trailing: Text(
                  _scheduledTime.format(context),
                  style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: accentColor),
                ),
                onTap: () => _selectTime(context),
              ),
              const Divider(height: 32),
              Text(
                "Pill Color",
                style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: primaryColor),
              ),
              const SizedBox(height: 16),
              _buildColorSelector(),
              const SizedBox(height: 48),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _scheduleDose,
                        icon: const Icon(Icons.add, color: Colors.white),
                        label: Text(
                          "Schedule Dose",
                          style: GoogleFonts.poppins(fontSize: 18, color: Colors.white),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 5,
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextFormField(
    TextEditingController controller,
    String label,
    IconData icon,
    String? Function(String?)? validator,
  ) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.poppins(color: primaryColor.withOpacity(0.8)),
        prefixIcon: Icon(icon, color: accentColor),
        filled: true,
        fillColor: softBlue,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      style: GoogleFonts.poppins(color: primaryColor),
      validator: validator,
    );
  }

  Widget _buildColorSelector() {
    return Center(
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: <Color>[
          Colors.blue, Colors.green, Colors.red, Colors.yellow,
          const Color.fromARGB(255, 249, 246, 250), Colors.orange, const Color.fromARGB(255, 212, 0, 117), Colors.grey,
        ].map((Color color) {
          return InkWell(
            onTap: () {
              setState(() {
                _selectedColor = color;
              });
            },
            child: CircleAvatar(
              radius: 20,
              backgroundColor: color,
              child: _selectedColor == color
                  ? const Icon(Icons.check, color: Colors.white)
                  : null,
            ),
          );
        }).toList(),
      ),
    );
  }
}