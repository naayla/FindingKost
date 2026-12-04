import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import '../models/user_role.dart';
import '../providers/app_state.dart';
import 'package:provider/provider.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = context.watch<AppState>().isDarkMode;

    return Scaffold(
      backgroundColor: colors.surface,
      body: Stack(
        children: [
          Positioned(
            top: -40,
            left: -50,
            child: Transform.rotate(
              angle: -0.2,
              child: Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: isDarkMode ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(36),
                ),
              ),
            ),
          ),
          Positioned(
            top: 120,
            right: -40,
            child: Transform.rotate(
              angle: 0.25,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: isDarkMode ? 0.15 : 0.10),
                  borderRadius: BorderRadius.circular(40),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 180,
            right: -60,
            child: Transform.rotate(
              angle: -0.15,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: isDarkMode ? 0.12 : 0.08),
                  borderRadius: BorderRadius.circular(44),
                ),
              ),
            ),
          ),
          // ====================================================

          // 2. Konten Utama (Teks & Tombol)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'FindingKost',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                          color: colors.onSurface,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Ganti tema',
                        onPressed: context.read<AppState>().toggleDarkMode,
                        icon: Icon(
                          isDarkMode
                              ? Icons.light_mode_outlined
                              : Icons.dark_mode_outlined,
                          color: colors.onSurface,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    'Temukan Ruang\nNyamanmu',
                    style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                      letterSpacing: -1.5,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Pilih peranmu untuk mulai mencari kos impian atau mengelola properti dengan mudah.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 48),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(initialRole: UserRole.pencariKost),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(27),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(width: 8),
                          Text(
                            'Masuk sebagai Pencari Kost',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(initialRole: UserRole.pemilikKost),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.onSurface,
                        side: BorderSide(
                          color: colors.outlineVariant.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(27),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(width: 8),
                          Text(
                            'Masuk sebagai Pemilik Kos',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: Text(
                      'Dengan masuk, kamu menyetujui Ketentuan & Kebijakan Privasi',
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}