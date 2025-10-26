import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class HealthCheckinPage extends StatefulWidget {
  final String? patientCode;

  const HealthCheckinPage({super.key, required this.patientCode});

  @override
  _HealthCheckinPageState createState() => _HealthCheckinPageState();
}

class _HealthCheckinPageState extends State<HealthCheckinPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _wellbeingController = TextEditingController();

  double _moodValue = 5.0;
  double _energyValue = 5.0;
  double _painValue = 0.0;
  bool _isLoading = false;

  final Color primaryColor = const Color(0xFF0A2E5B);
  final Color accentColor = const Color(0xFF1E88E5);
  final Color softBlue = const Color(0xFFE3F2FD);

  @override
  void dispose() {
    _wellbeingController.dispose();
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

  Future<void> _submitCheckin() async {
    if (_formKey.currentState!.validate()) {
      if (widget.patientCode == null) {
        _showSnackBar('Error: Patient not linked.', isError: true);
        return;
      }

      setState(() {
        _isLoading = true;
      });

      try {
        await FirebaseFirestore.instance
            .collection('patients')
            .doc(widget.patientCode)
            .collection('health_checkins')
            .add({
          'moodRating': _moodValue,
          'energyRating': _energyValue,
          'painRating': _painValue,
          'wellbeingNotes': _wellbeingController.text.trim(),
          'timestamp': Timestamp.now(),
        });

        _showSnackBar('Health check-in logged successfully!');
        if (mounted) {
          Navigator.of(context).pop();
        }
      } on FirebaseException catch (e) {
        _showSnackBar('Failed to log check-in: ${e.message}', isError: true);
      } catch (e) {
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
          "Log Health Check-in",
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
                "How are you feeling today?",
                style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: primaryColor),
              ),
              const SizedBox(height: 24),
              _buildRatingSection('Mood', _moodValue, (value) {
                setState(() {
                  _moodValue = value;
                });
              }, Icons.sentiment_satisfied_alt_outlined, 10),
              const SizedBox(height: 24),
              _buildRatingSection('Energy Level', _energyValue, (value) {
                setState(() {
                  _energyValue = value;
                });
              }, Icons.battery_full_outlined, 10),
              const SizedBox(height: 24),
              _buildRatingSection('Pain Level', _painValue, (value) {
                setState(() {
                  _painValue = value;
                });
              }, Icons.healing_outlined, 10),
              const SizedBox(height: 32),
              Text(
                "Notes on Well-being",
                style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: primaryColor),
              ),
              const SizedBox(height: 16),
              _buildWellbeingFormField(),
              const SizedBox(height: 48),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _submitCheckin,
                        icon: const Icon(Icons.check_circle_outline, color: Colors.white),
                        label: Text(
                          "Submit Check-in",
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

  Widget _buildRatingSection(String title, double value, Function(double) onChanged, IconData icon, int max) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: primaryColor),
            const SizedBox(width: 8),
            Text(
              '$title: ${value.toInt()}/$max',
              style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600, color: primaryColor),
            ),
          ],
        ),
        Slider(
          value: value,
          min: 0,
          max: max.toDouble(),
          divisions: max,
          activeColor: accentColor,
          inactiveColor: softBlue,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildWellbeingFormField() {
    return TextFormField(
      controller: _wellbeingController,
      decoration: InputDecoration(
        labelText: 'Describe how you feel...',
        labelStyle: GoogleFonts.poppins(color: primaryColor.withOpacity(0.8)),
        filled: true,
        fillColor: softBlue,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.all(16),
      ),
      maxLines: 4,
      style: GoogleFonts.poppins(color: primaryColor),
    );
  }
}