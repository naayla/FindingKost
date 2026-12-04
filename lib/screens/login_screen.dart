import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/user_role.dart';
import '../providers/app_state.dart';
import 'main_navigation_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  final UserRole initialRole; // Wajib membawa role dari WelcomeScreen

  const LoginScreen({super.key, required this.initialRole});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      UserCredential userCredential =
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final uid = userCredential.user!.uid;
      final userEmail =
          userCredential.user?.email ?? _emailController.text.trim();

      final userDoc =
      await FirebaseFirestore.instance.collection('users').doc(uid).get();

      final prefs = await SharedPreferences.getInstance();

      UserRole actualRole = widget.initialRole;
      String userName = prefs.getString('user_name') ?? '';
      String userPhone = prefs.getString('user_phone') ?? '';
      String userInstitution = prefs.getString('user_institution') ?? '';

      if (userDoc.exists && userDoc.data() != null) {
        final data = userDoc.data()!;
        final roleStr = (data['role'] ?? '').toString();

        if (roleStr == 'pemilik') {
          actualRole = UserRole.pemilikKost;
        } else if (roleStr == 'pencari') {
          actualRole = UserRole.pencariKost;
        }

        userName = (data['name'] ?? userName).toString();
        userPhone = (data['phone'] ?? userPhone).toString();
        userInstitution =
            (data['institutionOrBusiness'] ?? userInstitution).toString();

        await prefs.setString('user_name', userName);
        await prefs.setString('user_email', userEmail);
        await prefs.setString('user_phone', userPhone);
        await prefs.setString(
            'user_role', actualRole == UserRole.pemilikKost ? 'pemilik' : 'pencari');
        await prefs.setString('user_institution', userInstitution);
      }

      if (userName.isEmpty) {
        userName = actualRole == UserRole.pemilikKost
            ? 'Pemilik Kos'
            : 'Pencari Kost';
      }
      if (userInstitution.isEmpty && actualRole == UserRole.pemilikKost) {
        userInstitution = 'Pemilik Kos Mandiri';
      }

      if (mounted) {
        final appState = context.read<AppState>();
        appState.setCurrentUser(
          UserModel(
            id: uid,
            name: userName,
            email: userEmail,
            phone: userPhone,
            role: actualRole,
            institutionOrBusiness: userInstitution,
          ),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute<void>(
            builder: (_) => const MainNavigationScreen(),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      String message = 'Terjadi kesalahan saat masuk.';
      if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
        message = 'Email atau kata sandi salah / akun tidak ditemukan.';
      } else if (e.code == 'wrong-password') {
        message = 'Kata sandi salah.';
      } else if (e.code == 'invalid-email') {
        message = 'Format email tidak valid.';
      } else {
        message = e.message ?? message;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Terjadi kesalahan: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = context.watch<AppState>().isDarkMode;
    final isSeeker = widget.initialRole == UserRole.pencariKost;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(color: colors.surface),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back, color: colors.onSurface),
                      onPressed: () => Navigator.pop(context),
                    ),
                    IconButton(
                      tooltip: 'Ganti tema',
                      onPressed: context.read<AppState>().toggleDarkMode,
                      icon: Icon(
                        isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                        color: colors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: colors.primary.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.home_rounded, // <-- Diubah dari Icons.eco_rounded menjadi ikon rumah
                                color: colors.primary,
                                size: 30,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              isSeeker ? 'Your journey starts here' : 'Portal Pemilik Kos',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: colors.onSurface,
                                letterSpacing: -0.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isSeeker ? 'Telusuri perjalananmu' : 'Kelola properti dengan mudah',
                              style: TextStyle(
                                fontSize: 14,
                                color: colors.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 32),

                            // Field E-mail
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              style: const TextStyle(fontSize: 14),
                              validator: (v) => v == null || v.trim().isEmpty ? 'Email tidak boleh kosong' : null,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                                contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                                prefixIcon: Icon(Icons.mail_outline_rounded, size: 20, color: colors.onSurfaceVariant),
                                hintText: 'E-mail',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Field Password
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              style: const TextStyle(fontSize: 14),
                              validator: (v) => v == null || v.trim().isEmpty ? 'Kata sandi tidak boleh kosong' : null,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                                contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                                prefixIcon: Icon(Icons.lock_outline_rounded, size: 20, color: colors.onSurfaceVariant),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                    size: 20,
                                    color: colors.onSurfaceVariant,
                                  ),
                                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                ),
                                hintText: 'Password',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Tombol Sign In Utama
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: FilledButton(
                                onPressed: _isLoading ? null : _handleLogin,
                                style: FilledButton.styleFrom(
                                  backgroundColor: colors.primary,
                                  foregroundColor: colors.onPrimary,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                                  elevation: 0,
                                ),
                                child: _isLoading
                                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                    : const Text('Sign in', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Tautan ke Register
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('Don\'t have an account? ', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13)),
                                GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => RegisterScreen(initialRole: widget.initialRole)),
                                    );
                                  },
                                  child: Text(
                                    'Sign up',
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: colors.primary),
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
            ],
          ),
        ),
      ),
    );
  }
}