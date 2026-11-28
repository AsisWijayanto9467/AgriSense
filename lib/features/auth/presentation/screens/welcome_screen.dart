import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: Column(
                children: [
                  // ===== BRAND HEADER =====
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 2,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.eco,
                              color: AppColors.onPrimary, size: 22),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'AgriSense',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: AppColors.onSurface,
                            letterSpacing: -0.15,
                            height: 26 / 20,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ===== HERO + TITLE (scrollable) =====
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          const SizedBox(height: 24),

                          // --- Hero Card ---
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                  color: AppColors.outlineVariant),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF075E42)
                                      .withOpacity(0.10),
                                  blurRadius: 28,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              children: [
                                SizedBox(
                                  height: 288,
                                  width: double.infinity,
                                  child: Image.network(
                                    'https://lh3.googleusercontent.com/aida/ALJJyrDLI5OxOWHzOhxOQ37WWLV5G1jCX0tbfiTj3ep_eSfMMgHkzgJHQtfZDVolvlLLLshpt3Rb7u0QuSVFBakHvZfrYM8RRSY7QHUQFaukfoBcKkzm-6I7vixvZLrlIxsAKbSMSGkjyVP0gDzEbwPF6YSH0IS8_6RHKDAJERAGGei416CWpVBy99UjQYcGq3DBTpSgD60jONeCwUIoQRywROFYM4Cq1EV5m1vFMRtf99pq6XPs4Z8TxzZPMxw',
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      color: AppColors.primaryContainer,
                                      child: const Center(
                                        child: Icon(
                                          Icons.image_not_supported,
                                          size: 48,
                                          color: AppColors.onPrimaryContainer,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                // Badge AI
                                Positioned(
                                  left: 12,
                                  right: 12,
                                  bottom: 12,
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color:
                                          AppColors.surface.withOpacity(0.95),
                                      borderRadius:
                                          BorderRadius.circular(12),
                                      border: Border.all(
                                          color: AppColors.outlineVariant),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color:
                                                AppColors.healthyContainer,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: const Icon(
                                            Icons.psychology,
                                            size: 20,
                                            color:
                                                AppColors.onHealthyContainer,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        const Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'AI Plant Health Assistant',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.onSurface,
                                                  letterSpacing: 0.2,
                                                  height: 16 / 12,
                                                ),
                                              ),
                                              SizedBox(height: 2),
                                              Text(
                                                'Instant leaf checks & daily care',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors
                                                      .onSurfaceVariant,
                                                  letterSpacing: 0.1,
                                                  height: 17 / 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 24),

                          // --- Judul + Subjudul ---
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Column(
                              children: [
                                Text(
                                  'Grow Smarter with AgriSense',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.onSurface,
                                    letterSpacing: -0.25,
                                    height: 34 / 28,
                                  ),
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'Monitor your plants, detect potential diseases, and discover smarter ways to care for your garden.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w400,
                                    color: AppColors.onSurfaceVariant,
                                    height: 22 / 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),

                  // ===== ACTIONS =====
                  const SizedBox(height: 16),

                  // Primary: Get Started → Register
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () => context.push('/register'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        elevation: 0,
                        shape: const StadiumBorder(),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Get Started',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.1,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward, size: 18),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Secondary: I Already Have Account → Login
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () => context.push('/login'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryContainer,
                        foregroundColor: AppColors.onPrimaryContainer,
                        elevation: 0,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'I Already Have an Account',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}