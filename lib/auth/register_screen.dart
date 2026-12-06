import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool isLoading = false;
  bool hidePassword = true;
  bool hideConfirmPassword = true;

  final supabase = Supabase.instance.client;

  // OpenAI-inspired colors
  static const Color background = Color(0xFF212121);
  static const Color card = Color(0xFF303030);
  static const Color green = Color(0xFF10A37F);
  static const Color white = Color(0xFFFFFFFF);
  static const Color grey = Color(0xFFB4B4B4);

  // Password requirements
  bool get hasMinLength => passwordController.text.length >= 10;

  bool get hasUppercase => RegExp(r'[A-Z]').hasMatch(passwordController.text);

  bool get hasLowercase => RegExp(r'[a-z]').hasMatch(passwordController.text);

  bool get hasNumber => RegExp(r'[0-9]').hasMatch(passwordController.text);

  bool get hasSpecialChar =>
      RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(passwordController.text);

  bool get isPasswordValid =>
      hasMinLength &&
      hasUppercase &&
      hasLowercase &&
      hasNumber &&
      hasSpecialChar;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Individual password requirement indicator
  Widget passwordRequirement(String text, bool isValid) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle : Icons.circle_outlined,
            color: isValid ? green : grey,
            size: 17,
          ),
          const SizedBox(width: 9),
          Text(
            text,
            style: TextStyle(color: isValid ? green : grey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // Display password requirements
  Widget passwordRequirements() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Password must contain:',
          style: TextStyle(
            color: grey,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        passwordRequirement('At least 10 characters', hasMinLength),
        passwordRequirement('One uppercase letter (A-Z)', hasUppercase),
        passwordRequirement('One lowercase letter (a-z)', hasLowercase),
        passwordRequirement('One number (0-9)', hasNumber),
        passwordRequirement('One special character (!@#\$...)', hasSpecialChar),
      ],
    );
  }

  Future<void> registerUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    try {
      final response = await supabase.auth.signUp(
        email: emailController.text.trim(),
        password: passwordController.text,
        data: {'full_name': nameController.text.trim()},
      );

      if (!mounted) return;

      setState(() => isLoading = false);

      final message = response.session != null
          ? 'Account created successfully!'
          : 'Registration successful! Please verify your email.';

      Navigator.pop(context, message);
    } on AuthException catch (e) {
      if (mounted) {
        showMessage(e.message);
      }
    } catch (e) {
      if (mounted) {
        showMessage('Something went wrong: $e');
      }
    } finally {
      if (mounted && isLoading) {
        setState(() => isLoading = false);
      }
    }
  }

  Widget inputField({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    bool password = false,
    bool confirmPassword = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: white,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 9),

        TextFormField(
          controller: controller,
          obscureText: password
              ? hidePassword
              : confirmPassword
              ? hideConfirmPassword
              : false,

          // Rebuild password indicators while typing
          onChanged: password ? (_) => setState(() {}) : null,

          style: const TextStyle(color: white),
          keyboardType: password || confirmPassword
              ? TextInputType.visiblePassword
              : label == 'Email address'
              ? TextInputType.emailAddress
              : TextInputType.name,

          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'This field is required';
            }

            if (label == 'Email address' &&
                !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())) {
              return 'Enter a valid email address';
            }

            if (password && !isPasswordValid) {
              return 'Password does not meet all requirements';
            }

            if (confirmPassword && value != passwordController.text) {
              return 'Passwords do not match';
            }

            return null;
          },

          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: grey),
            prefixIcon: Icon(icon, color: grey),
            suffixIcon: password || confirmPassword
                ? IconButton(
                    onPressed: () {
                      setState(() {
                        if (password) {
                          hidePassword = !hidePassword;
                        } else {
                          hideConfirmPassword = !hideConfirmPassword;
                        }
                      });
                    },
                    icon: Icon(
                      (password ? hidePassword : hideConfirmPassword)
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: grey,
                    ),
                  )
                : null,
            filled: true,
            fillColor: background,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 17,
              horizontal: 15,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF565656)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: green, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.redAccent),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.redAccent),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFF454545)),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.auto_awesome, color: green, size: 45),

                      const SizedBox(height: 20),

                      const Text(
                        'Create Account',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: white,
                          fontSize: 27,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 10),

                      const Text(
                        'Join us and get started today.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: grey, fontSize: 14),
                      ),

                      const SizedBox(height: 30),

                      inputField(
                        label: 'Full Name',
                        hint: 'Enter your full name',
                        icon: Icons.person_outline,
                        controller: nameController,
                      ),

                      const SizedBox(height: 20),

                      inputField(
                        label: 'Email address',
                        hint: 'name@example.com',
                        icon: Icons.email_outlined,
                        controller: emailController,
                      ),

                      const SizedBox(height: 20),

                      inputField(
                        label: 'Password',
                        hint: 'Create a password',
                        icon: Icons.lock_outline,
                        controller: passwordController,
                        password: true,
                      ),

                      const SizedBox(height: 14),

                      passwordRequirements(),

                      const SizedBox(height: 20),

                      inputField(
                        label: 'Confirm Password',
                        hint: 'Re-enter your password',
                        icon: Icons.lock_outline,
                        controller: confirmPasswordController,
                        confirmPassword: true,
                      ),

                      const SizedBox(height: 28),

                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : registerUser,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: green,
                            foregroundColor: white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: isLoading
                              ? const SizedBox(
                                  height: 23,
                                  width: 23,
                                  child: CircularProgressIndicator(
                                    color: white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Create Account',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Already have an account? ',
                            style: TextStyle(color: grey, fontSize: 13),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.pop(context);
                            },
                            child: const Text(
                              'Sign In',
                              style: TextStyle(
                                color: green,
                                fontWeight: FontWeight.bold,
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
      ),
    );
  }
}
