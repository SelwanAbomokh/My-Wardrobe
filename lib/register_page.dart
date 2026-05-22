import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_theme.dart';
import 'auth_form_field.dart';
import 'auth_page_header.dart';
import 'auth_service.dart';
import 'glass_card.dart';
import 'gradient_action_button.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final AuthService _authService = AuthService();
  final _firestore = FirebaseFirestore.instance;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String _selectedGender = "Male";
  double _age = 18;
  bool _loading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String get _name => _nameController.text.trim();
  String get _email => _emailController.text.trim();
  int get _ageValue => _age.toInt();

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final userCredential = await _authService.register(
        email: _email,
        password: _passwordController.text,
      );
      final user = userCredential.user;
      if (user == null) throw Exception("User registration failed.");

      await user.updateDisplayName(_name);
      await _firestore.collection("users").doc(user.uid).set({
        "name": _name,
        "email": _email,
        "gender": _selectedGender,
        "age": _ageValue,
        "createdAt": Timestamp.now(),
      });

      if (!mounted) return;
      _showMessage("Registration successful!");
      Navigator.pushReplacementNamed(context, "/home");
    } catch (e) {
      if (!mounted) return;
      _showMessage("Registration failed: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(gradient: AppTheme.appGradient),
          child: SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 40,
                ),
                child: Column(
                  children: [
                    const AuthPageHeader(
                      subtitle: "Create your personal fashion world",
                      topSpacing: 0,
                    ),

                    const SizedBox(height: 40),

                    GlassCard(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            AuthFormField(
                              controller: _nameController,
                              label: "Full Name",
                              icon: Icons.person,
                            ),

                            const SizedBox(height: 16),

                            AuthFormField(
                              controller: _emailController,
                              label: "Email",
                              icon: Icons.email,
                            ),

                            const SizedBox(height: 16),

                            AuthFormField(
                              controller: _passwordController,
                              label: "Password",
                              icon: Icons.lock,
                              obscureText: true,
                            ),

                            const SizedBox(height: 24),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _aestheticGender("Male", Icons.male),
                                _aestheticGender("Female", Icons.female),
                              ],
                            ),

                            const SizedBox(height: 24),

                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Age: $_ageValue",
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),

                                Slider(
                                  value: _age,
                                  min: 10,
                                  max: 100,
                                  divisions: 90,
                                  label: _ageValue.toString(),
                                  onChanged: (value) => setState(() => _age = value),
                                  activeColor: AppTheme.primary,
                                  inactiveColor: Colors.deepPurple.shade100,
                                ),
                              ],
                            ),

                            const SizedBox(height: 28),

                            GradientActionButton(
                              label: "Create Account",
                              onTap: _loading ? null : _register,
                              isLoading: _loading,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text("Already have an account? "),

                        GestureDetector(
                          onTap: () => Navigator.pushNamed(context, "/login"),
                          child: const Text(
                            "Login",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _aestheticGender(String gender, IconData icon) {
    final isSelected = _selectedGender == gender;

    return GestureDetector(
      onTap: () => setState(() => _selectedGender = gender),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 26),
        decoration: BoxDecoration(
          gradient: isSelected ? AppTheme.buttonGradient : null,
          color: isSelected ? null : Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? Colors.white : AppTheme.primary),
            const SizedBox(width: 8),
            Text(
              gender,
              style: TextStyle(
                color: isSelected ? Colors.white : AppTheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
