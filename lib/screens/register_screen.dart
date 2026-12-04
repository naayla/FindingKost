import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_role.dart';
import '../providers/app_state.dart';
import '../services/firebase_service.dart';

class RegisterScreen extends StatefulWidget {
  final UserRole initialRole;

  const RegisterScreen({super.key, required this.initialRole});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _institutionController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _institutionController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final isSeeker = widget.initialRole == UserRole.pencariKost;
      final institution = _institutionController.text.trim().isNotEmpty
          ? _institutionController.text.trim()
          : (!isSeeker ? 'Pemilik Kos Mandiri' : '');

      await FirebaseService().saveOrUpdateUser(
        uid: userCredential.user!.uid,
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        role: isSeeker ? 'pencari' : 'pemilik',
        institutionOrBusiness: institution,
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_name', _nameController.text.trim());
      await prefs.setString('user_email', _emailController.text.trim());
      await prefs.setString('user_password', _passwordController.text.trim());
      await prefs.setString('user_phone', _phoneController.text.trim());
      await prefs.setString('user_role', isSeeker ? 'pencari' : 'pemilik');
      await prefs.setString('user_institution', institution);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pendaftaran berhasil! Akun sudah terdaftar.'),
            backgroundColor: Color(0xFF2D6A4F),
          ),
        );
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      String message = 'Pendaftaran gagal';
      if (e.code == 'weak-password') {
        message = 'Kata sandi terlalu lemah.';
      } else if (e.code == 'email-already-in-use') {
        message = 'Email sudah terdaftar di sistem.';
      } else if (e.code == 'invalid-email') {
        message = 'Format email tidak valid.';
      } else {
        message = e.message ?? 'Terjadi kesalahan.';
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
                              'Your journey starts here',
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
                              isSeeker ? 'Daftar sebagai Pencari Kost' : 'Daftar sebagai Pemilik Kos',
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

                            // Field Username
                            TextFormField(
                              controller: _nameController,
                              style: const TextStyle(fontSize: 14),
                              validator: (v) => v == null || v.trim().isEmpty ? 'Username tidak boleh kosong' : null,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                                contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                                prefixIcon: Icon(Icons.person_outline_rounded, size: 20, color: colors.onSurfaceVariant),
                                hintText: 'Username',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Field Kondisional (Institusi jika Pencari, Nomor HP jika Pemilik)
                            if (isSeeker)
                              TextFormField(
                                controller: _institutionController,
                                style: const TextStyle(fontSize: 14),
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                                  contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                                  prefixIcon: Icon(Icons.school_outlined, size: 20, color: colors.onSurfaceVariant),
                                  hintText: 'Institusi / Kampus (Opsional)',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                                ),
                              )
                            else
                              TextFormField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                style: const TextStyle(fontSize: 14),
                                validator: (v) => v == null || v.trim().isEmpty ? 'Nomor WhatsApp wajib diisi' : null,
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                                  contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                                  prefixIcon: Icon(Icons.phone_outlined, size: 20, color: colors.onSurfaceVariant),
                                  hintText: 'Nomor WhatsApp',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                                ),
                              ),
                            const SizedBox(height: 14),

                            // Field Password
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              style: const TextStyle(fontSize: 14),
                              validator: (v) => v != null && v.length < 8 ? 'Minimal 8 karakter' : null,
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
                            const SizedBox(height: 14),

                            // Field Confirm Password
                            TextFormField(
                              controller: _confirmPasswordController,
                              obscureText: _obscureConfirmPassword,
                              style: const TextStyle(fontSize: 14),
                              validator: (v) => v != _passwordController.text ? 'Kata sandi tidak cocok' : null,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                                contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                                prefixIcon: Icon(Icons.lock_outline_rounded, size: 20, color: colors.onSurfaceVariant),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscureConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                    size: 20,
                                    color: colors.onSurfaceVariant,
                                  ),
                                  onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                                ),
                                hintText: 'Confirm password',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Tombol Sign Up Utama
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: FilledButton(
                                onPressed: _isLoading ? null : _handleRegister,
                                style: FilledButton.styleFrom(
                                  backgroundColor: colors.primary,
                                  foregroundColor: colors.onPrimary,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                                  elevation: 0,
                                ),
                                child: _isLoading
                                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                    : const Text('Sign up', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Tautan ke Sign In
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('Already have an account? ', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13)),
                                GestureDetector(
                                  onTap: () => Navigator.pop(context),
                                  child: Text(
                                    'Sign in',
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