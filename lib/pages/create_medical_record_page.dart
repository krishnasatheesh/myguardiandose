import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class CreateMedicalRecordPage extends StatefulWidget {
  final String? patientCode;

  const CreateMedicalRecordPage({super.key, required this.patientCode});

  @override
  _CreateMedicalRecordPageState createState() => _CreateMedicalRecordPageState();
}

class _CreateMedicalRecordPageState extends State<CreateMedicalRecordPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _diagnosisController = TextEditingController();
  final TextEditingController _doctorNameController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  DateTime? _selectedDate;
  bool _isUploading = false;

  final Color primaryColor = const Color(0xFF0A2E5B);
  final Color accentColor = const Color(0xFF1E88E5);
  final Color softBlue = const Color(0xFFE3F2FD);

  @override
  void dispose() {
    _titleController.dispose();
    _diagnosisController.dispose();
    _doctorNameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // Centralized function for showing consistent snack bars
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

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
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
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _uploadRecord() async {
    if (!mounted) return;
    
    if (widget.patientCode == null) {
      _showSnackBar('Error: Patient not linked.', isError: true);
      return;
    }

    if (_formKey.currentState!.validate()) {
      setState(() {
        _isUploading = true;
      });

      try {
        await FirebaseFirestore.instance
            .collection('patients')
            .doc(widget.patientCode)
            .collection('medical_records')
            .add({
          'title': _titleController.text.trim(),
          'diagnosis': _diagnosisController.text.trim(),
          'doctorName': _doctorNameController.text.trim(),
          'notes': _notesController.text.trim(),
          'recordDate': _selectedDate != null ? Timestamp.fromDate(_selectedDate!) : null,
          'timestamp': Timestamp.now(),
        });

        _showSnackBar('Medical record saved successfully!');
        
        if (mounted) {
          Navigator.of(context).pop();
        }
      } on FirebaseException catch (e) {
        _showSnackBar('Failed to save medical record: ${e.message}', isError: true);
      } catch (e) {
        _showSnackBar('An unexpected error occurred: $e', isError: true);
      } finally {
        if (mounted) {
          setState(() {
            _isUploading = false;
          });
        }
      }
    } else {
      _showSnackBar('Please fill out all required fields.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          "Create Medical Record",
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
                "Record Details",
                style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: primaryColor),
              ),
              const SizedBox(height: 16),
              _buildTextFormField(
                _titleController,
                'Title (e.g., Hospital Bill, X-Ray Bill)',
                Icons.description_outlined,
                (value) => value!.isEmpty ? 'Please enter a title.' : null,
              ),
              const SizedBox(height: 16),
              _buildTextFormField(
                _diagnosisController,
                'Disease or Diagnosis',
                Icons.sick_outlined,
                (value) => value!.isEmpty ? 'Please enter a diagnosis.' : null,
              ),
              const SizedBox(height: 16),
              _buildTextFormField(
                _doctorNameController,
                "Doctor's Name",
                Icons.person_outline,
                (value) => value!.isEmpty ? 'Please enter the doctor\'s name.' : null,
              ),
              const SizedBox(height: 16),
              _buildTextFormField(
                _notesController,
                'Additional Notes',
                Icons.notes_outlined,
                null,
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Icon(Icons.calendar_today_outlined, color: accentColor),
                title: Text(
                  _selectedDate == null
                      ? 'Select Date of Record'
                      : 'Record Date: ${MaterialLocalizations.of(context).formatShortDate(_selectedDate!)}',
                  style: GoogleFonts.poppins(fontSize: 16, color: primaryColor),
                ),
                onTap: () => _selectDate(context),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () {
                  _showSnackBar('File upload functionality is not currently enabled.', isError: true);
                },
                icon: const Icon(Icons.upload_file, color: Colors.black54),
                label: const Text("Choose a Medical Bill"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: softBlue,
                  foregroundColor: primaryColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 48),
              _isUploading
                  ? const Center(child: CircularProgressIndicator())
                  : SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _uploadRecord,
                        icon: const Icon(Icons.save_outlined, color: Colors.white),
                        label: Text(
                          "Save Medical Record",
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
    String? Function(String?)? validator, {
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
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
}