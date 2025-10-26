import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'guardian_home_page.dart';
import 'patient_home_page.dart';
import 'signup_page.dart';
import 'forgot_password_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPatient = true;
  // Changed to true to make Patient the default
  bool _isLoading = false;
  bool _rememberMe = false;
  final Color primaryColor = const Color.fromARGB(255, 94, 184, 72);
  final Color accentColor = const Color.fromARGB(255, 163, 172, 180);
  final Color softGrey = Colors.grey[600]!;

  @override
  void initState() {
    super.initState();
    _loadLastEmail();
  }

  Future<void> _loadLastEmail() async {
    final prefs = await SharedPreferences.getInstance();
    final lastEmail = prefs.getString('lastEmail');
    final rememberMe = prefs.getBool('rememberMe') ?? false;
    final lastUserIsPatient = prefs.getBool('lastUserIsPatient') ?? true;

    if (lastEmail != null && rememberMe) {
      _emailController.text = lastEmail;
      setState(() {
        _rememberMe = rememberMe;
        _isPatient = lastUserIsPatient;
      });
    }
  }

  void _onUserTypeChanged(bool value) {
    setState(() {
      _isPatient = value;
      _emailController.clear(); // Clear email when switching user type
    });
  }

  Future<void> _login() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        print(
          'Attempting login as ${_isPatient ? "patient" : "guardian"} with email: ${_emailController.text.trim()}',
        );

        UserCredential userCredential = await FirebaseAuth.instance
            .signInWithEmailAndPassword(
              email: _emailController.text.trim(),
              password: _passwordController.text.trim(),
            );

        final userUid = userCredential.user!.uid;

        if (_isPatient) {
          final patientDoc = await FirebaseFirestore.instance
              .collection('patients')
              .doc(userUid)
              .get();
          if (!patientDoc.exists) {
            await FirebaseAuth.instance.signOut();
            throw Exception(
              'No patient account found for this email. Check your login type.',
            );
          }
          if (mounted) {
            // Corrected navigation: Clears the stack before pushing the new page
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => const PatientHomePage()),
              (Route<dynamic> route) => false,
            );
          }
        } else {
          final guardianDoc = await FirebaseFirestore.instance
              .collection('guardians')
              .doc(userUid)
              .get();
          if (!guardianDoc.exists) {
            await FirebaseAuth.instance.signOut();
            throw Exception(
              'No guardian account found for this email. Check your login type.',
            );
          }
          if (mounted) {
            // Corrected navigation: Clears the stack before pushing the new page
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => const GuardianHomePage()),
              (Route<dynamic> route) => false,
            );
          }
        }

        final prefs = await SharedPreferences.getInstance();
        if (_rememberMe) {
          await prefs.setString('lastEmail', _emailController.text.trim());
          await prefs.setBool('lastUserIsPatient', _isPatient);
        } else {
          await prefs.remove('lastEmail');
          await prefs.remove('lastUserIsPatient');
        }
        await prefs.setBool('rememberMe', _rememberMe);
      } on FirebaseAuthException catch (e) {
        String message;
        switch (e.code) {
          case 'user-not-found':
          case 'wrong-password':
            message = 'Invalid email or password.';
            break;
          default:
            message = 'Login error: ${e.message}';
        }
        _showErrorSnackBar(message);
      } catch (e) {
        _showErrorSnackBar('Unexpected error: $e');
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message, style: GoogleFonts.roboto()),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          Colors.transparent, // Set scaffold background to transparent
      body: Container(
        // This container will hold the gradient background
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [primaryColor.withOpacity(0.1), Colors.white],
          ),
        ),
        child: SafeArea(
          // SafeArea is now inside the gradient container
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 30),
                  Image.asset(
                    'assets/icon/myguardiandoselogo.png',
                    height: 120,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "Welcome to My Guardian Dose",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.roboto(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: softGrey,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _onUserTypeChanged(false),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: !_isPatient
                                ? primaryColor
                                : Colors.grey[200],
                            foregroundColor: !_isPatient
                                ? Colors.white
                                : Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: !_isPatient ? 4 : 0,
                            textStyle: GoogleFonts.roboto(fontSize: 16),
                          ),
                          child: const Text('Guardian'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _onUserTypeChanged(true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isPatient
                                ? primaryColor
                                : Colors.grey[200],
                            foregroundColor: _isPatient
                                ? Colors.white
                                : Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: _isPatient ? 4 : 0,
                            textStyle: GoogleFonts.roboto(fontSize: 16),
                          ),
                          child: const Text('Patient'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildTextFormField(
                    controller: _emailController,
                    labelText: _isPatient
                        ? "Patient's Email Address"
                        : "Guardian's Email Address",
                    prefixIcon: Icons.email,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) => value == null || !value.contains('@')
                        ? 'Please enter a valid email'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  _buildTextFormField(
                    controller: _passwordController,
                    labelText: "Password",
                    prefixIcon: Icons.lock,
                    obscureText: true,
                    validator: (value) => value == null || value.isEmpty
                        ? 'Please enter your password'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  CheckboxListTile(
                    title: Text(
                      "Remember Me",
                      style: GoogleFonts.roboto(color: primaryColor),
                    ),
                    value: _rememberMe,
                    onChanged: (bool? value) {
                      setState(() {
                        _rememberMe = value!;
                      });
                    },
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: primaryColor,
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _login,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: GoogleFonts.roboto(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                        elevation: 6,
                        shadowColor: primaryColor.withOpacity(0.3),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Text("Log In"),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/forgot'),
                    style: TextButton.styleFrom(
                      foregroundColor: primaryColor,
                      textStyle: GoogleFonts.roboto(fontSize: 16),
                    ),
                    child: const Text("Forgot Password?"),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () =>
                          Navigator.pushReplacementNamed(context, '/signup'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        side: BorderSide(color: primaryColor, width: 2),
                        textStyle: GoogleFonts.roboto(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      child: const Text("New here? Create an account"),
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
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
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
