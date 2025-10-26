import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login_page.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  _SignupPageState createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _guardianEmailController = TextEditingController();
  final _guardianPasswordController = TextEditingController();
  final _guardianConfirmPasswordController = TextEditingController();
  final _guardianNameController = TextEditingController();
  
  final _patientEmailController = TextEditingController();
  final _patientPasswordController = TextEditingController();
  final _patientConfirmPasswordController = TextEditingController();
  final _patientNameController = TextEditingController();

  bool _isLoading = false;
  final Color primaryColor = const Color.fromARGB(255, 67, 47, 139);
  final Color accentColor = const Color(0xFF42A5F5); // Adjusted accent color for better contrast
  final Color softGrey = Colors.grey[600]!;

  Future<void> _signup() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      String? guardianUid;
      String? patientUid;
      String guardianEmail = _guardianEmailController.text.trim();
      String patientEmail = _patientEmailController.text.trim();

      try {
        // Create guardian user
        UserCredential guardianCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: guardianEmail,
          password: _guardianPasswordController.text.trim(),
        );
        guardianUid = guardianCredential.user!.uid;

        // Sign out to create patient user
        await FirebaseAuth.instance.signOut();

        // Create patient user
        UserCredential patientCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: patientEmail,
          password: _patientPasswordController.text.trim(),
        );
        patientUid = patientCredential.user!.uid;

        // Re-sign in as guardian before Firestore writes
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: guardianEmail,
          password: _guardianPasswordController.text.trim(),
        );

        // Prepare and store guardian data
        final guardianData = {
          'email': guardianEmail,
          'name': _guardianNameController.text.trim(),
          'patientUid': patientUid,
          'createdAt': FieldValue.serverTimestamp(),
        };
        await FirebaseFirestore.instance.collection('guardians').doc(guardianUid).set(guardianData);

        // Prepare and store patient data
        final patientData = {
          'name': _patientNameController.text.trim(),
          'guardianUid': guardianUid,
          'patientEmail': patientEmail,
          'createdAt': FieldValue.serverTimestamp(),
        };
        await FirebaseFirestore.instance.collection('patients').doc(patientUid).set(patientData);

        // Save guardian email for login convenience
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('lastEmail', guardianEmail);

        if (mounted) {
          _showSuccessSnackBar('Signup successful! Please log in.');
          Navigator.pushReplacementNamed(context, '/login');
        }
      } on FirebaseAuthException catch (e) {
        String message;
        if (e.code == 'weak-password') {
          message = 'The password is too weak.';
        } else if (e.code == 'email-already-in-use') {
          message = 'An account already exists for one of the emails.';
        } else {
          message = 'Authentication error: ${e.message}';
        }
        _showErrorSnackBar(message);
        await _cleanupFailedSignup(guardianUid, patientUid);
      } catch (e) {
        _showErrorSnackBar('Unexpected error: $e');
        await _cleanupFailedSignup(guardianUid, patientUid);
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _cleanupFailedSignup(String? guardianUid, String? patientUid) async {
    try {
      await FirebaseAuth.instance.signOut();
      if (guardianUid != null) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(email: _guardianEmailController.text.trim(), password: _guardianPasswordController.text.trim());
        if (FirebaseAuth.instance.currentUser?.uid == guardianUid) {
          await FirebaseAuth.instance.currentUser?.delete();
        }
      }
      if (patientUid != null) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(email: _patientEmailController.text.trim(), password: _patientPasswordController.text.trim());
        if (FirebaseAuth.instance.currentUser?.uid == patientUid) {
          await FirebaseAuth.instance.currentUser?.delete();
        }
      }
    } catch (e) {
      print('Error during cleanup: $e');
    }
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message, style: GoogleFonts.roboto()), backgroundColor: Colors.red),
      );
    }
  }

  void _showSuccessSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message, style: GoogleFonts.roboto()), backgroundColor: Colors.green),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent, // Set scaffold background to transparent
      body: Container( // This container will hold the gradient background
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [primaryColor.withOpacity(0.1), Colors.white],
          ),
        ),
        child: SafeArea( // SafeArea is now inside the gradient container
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 20),
                  Image.asset("assets/icon/myguardiandoselogo.png", height: 120),
                  const SizedBox(height: 20),
                  Text(
                    "Join My Guardian Dose",
                    style: GoogleFonts.roboto(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 30),

                  // Guardian fields
                  Text("Guardian Information", style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: primaryColor)),
                  const SizedBox(height: 10),
                  _buildTextFormField(
                    controller: _guardianNameController,
                    labelText: "Guardian's Full Name",
                    prefixIcon: Icons.person,
                    validator: (value) => value == null || value.trim().isEmpty ? 'Please enter the guardian\'s name' : null,
                  ),
                  const SizedBox(height: 12),
                  _buildTextFormField(
                    controller: _guardianEmailController,
                    labelText: "Guardian's Email",
                    prefixIcon: Icons.email,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) => value == null || !value.contains('@') ? 'Please enter a valid email' : null,
                  ),
                  const SizedBox(height: 12),
                  _buildTextFormField(
                    controller: _guardianPasswordController,
                    labelText: "Password",
                    prefixIcon: Icons.lock,
                    obscureText: true,
                    validator: (value) => value == null || value.length < 6 ? 'Password must be at least 6 characters' : null,
                  ),
                  const SizedBox(height: 12),
                  _buildTextFormField(
                    controller: _guardianConfirmPasswordController,
                    labelText: "Confirm Password",
                    prefixIcon: Icons.lock,
                    obscureText: true,
                    validator: (value) => value != _guardianPasswordController.text ? 'Passwords do not match' : null,
                  ),
                  
                  const SizedBox(height: 40),
                  
                  // Patient fields
                  Text("Patient Information", style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: primaryColor)),
                  const SizedBox(height: 10),
                  _buildTextFormField(
                    controller: _patientNameController,
                    labelText: "Patient's Full Name",
                    prefixIcon: Icons.healing,
                    validator: (value) => value == null || value.trim().isEmpty ? 'Please enter the patient\'s name' : null,
                  ),
                  const SizedBox(height: 12),
                  _buildTextFormField(
                    controller: _patientEmailController,
                    labelText: "Patient's Email",
                    prefixIcon: Icons.email,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) => value == null || !value.contains('@') ? 'Please enter a valid email' : null,
                  ),
                  const SizedBox(height: 12),
                  _buildTextFormField(
                    controller: _patientPasswordController,
                    labelText: "Password",
                    prefixIcon: Icons.lock,
                    obscureText: true,
                    validator: (value) => value == null || value.length < 6 ? 'Password must be at least 6 characters' : null,
                  ),
                  const SizedBox(height: 12),
                  _buildTextFormField(
                    controller: _patientConfirmPasswordController,
                    labelText: "Confirm Password",
                    prefixIcon: Icons.lock,
                    obscureText: true,
                    validator: (value) => value != _patientPasswordController.text ? 'Passwords do not match' : null,
                  ),

                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _signup,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        textStyle: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold),
                        elevation: 6,
                        shadowColor: primaryColor.withOpacity(0.3),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
                            )
                          : const Text("Create Accounts"),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        side: BorderSide(color: primaryColor, width: 2),
                        textStyle: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      child: const Text("Already have an account? Log in"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextFormField({
    required TextEditingController controller,
    required String labelText,
    required IconData prefixIcon,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      style: GoogleFonts.roboto(fontSize: 18),
      decoration: InputDecoration(
        labelText: labelText,
        labelStyle: GoogleFonts.roboto(fontSize: 16, color: softGrey),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        prefixIcon: Icon(prefixIcon, color: primaryColor),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accentColor, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primaryColor.withOpacity(0.2)),
        ),
      ),
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,
    );
  }
}