import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class ScanProgressDialog extends StatefulWidget {
  final String currentStep;
  final double progress;
  final String message;

  const ScanProgressDialog({
    super.key,
    required this.currentStep,
    required this.progress,
    required this.message,
  });

  @override
  State<ScanProgressDialog> createState() => _ScanProgressDialogState();
}

class _ScanProgressDialogState extends State<ScanProgressDialog>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _progressController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _progressAnimation;

  double _displayedProgress = 0.0;
  String _activeStep = 'extract';
  String _activeMessage = 'Memulai analisis citra makanan...';

  // Define step metadata
  final List<Map<String, dynamic>> _steps = [
    {
      'id': 'extract',
      'label': 'Ekstraksi',
      'fullLabel': 'Mengekstraksi citra makanan',
      'icon': Icons.center_focus_strong_rounded,
      'threshold': 0.20,
    },
    {
      'id': 'composition',
      'label': 'Bahan & TKPI',
      'fullLabel': 'Mencocokkan database TKPI',
      'icon': Icons.dataset_linked_rounded,
      'threshold': 0.45,
    },
    {
      'id': 'nutrition',
      'label': 'Hitung Gizi',
      'fullLabel': 'Menghitung rincian nilai gizi',
      'icon': Icons.calculate_rounded,
      'threshold': 0.70,
    },
    {
      'id': 'recommendation',
      'label': 'Rekomendasi',
      'fullLabel': 'Menyusun rekomendasi kesehatan',
      'icon': Icons.health_and_safety_rounded,
      'threshold': 0.90,
    },
    {
      'id': 'result',
      'label': 'Hasil',
      'fullLabel': 'Menyiapkan laporan analisis',
      'icon': Icons.task_alt_rounded,
      'threshold': 1.0,
    },
  ];

  @override
  void initState() {
    super.initState();

    // Pulse animation for scanner lens halo
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.12).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Continuous smooth progress animation controller
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );

    _progressAnimation = Tween<double>(begin: 0.0, end: 0.92).animate(
      CurvedAnimation(parent: _progressController, curve: Curves.decelerate),
    );

    _progressController.addListener(() {
      if (widget.progress < 1.0) {
        setState(() {
          _displayedProgress = _progressAnimation.value;
          _updateActiveStepAndMessage();
        });
      }
    });

    _progressController.forward();

    _displayedProgress = widget.progress;
    _activeStep = widget.currentStep;
    _activeMessage = widget.message.isNotEmpty ? widget.message : 'Memulai analisis...';
  }

  @override
  void didUpdateWidget(ScanProgressDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.progress != oldWidget.progress) {
      if (widget.progress >= 1.0) {
        // API completed, smoothly complete to 100%
        _progressController.stop();
        setState(() {
          _displayedProgress = 1.0;
          _activeStep = 'result';
          _activeMessage = 'Analisis Selesai!';
        });
      } else if (widget.progress > _displayedProgress) {
        setState(() {
          _displayedProgress = widget.progress;
          _updateActiveStepAndMessage();
        });
      }
    }
  }

  void _updateActiveStepAndMessage() {
    if (_displayedProgress >= 0.90) {
      _activeStep = 'result';
      _activeMessage = 'Menyiapkan ringkasan analisis gizi...';
    } else if (_displayedProgress >= 0.70) {
      _activeStep = 'recommendation';
      _activeMessage = 'Menyusun rekomendasi kecukupan gizi...';
    } else if (_displayedProgress >= 0.45) {
      _activeStep = 'nutrition';
      _activeMessage = 'Menghitung rincian kalori, makro & mikro...';
    } else if (_displayedProgress >= 0.20) {
      _activeStep = 'composition';
      _activeMessage = 'Mencocokkan komposisi dengan database TKPI...';
    } else {
      _activeStep = 'extract';
      _activeMessage = 'Mengekstraksi elemen visual & bahan...';
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final percent = (_displayedProgress * 100).clamp(0, 100).toInt();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.18),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Scanner Icon with Halo Animation
            ScaleTransition(
              scale: _pulseAnimation,
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primary.withOpacity(0.15),
                      AppColors.accent.withOpacity(0.25),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.2),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary,
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      size: 28,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Title & Subtitle
            const Text(
              'Menganalisis Makanan',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Gizilens Smart Vision AI Engine',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary.withOpacity(0.8),
                fontWeight: FontWeight.w500,
              ),
            ),

            const SizedBox(height: 24),

            // Percentage Header + Smooth Progress Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Progres Analisis',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '$percent%',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Smooth Animated Progress Bar Track
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 10,
                width: double.infinity,
                color: AppColors.secondary,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    widthFactor: _displayedProgress.clamp(0.01, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.primary,
                            AppColors.accent,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withOpacity(0.5),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Live Status Box
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primary.withOpacity(0.12),
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _activeMessage,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Step Pipeline Indicator
            _buildPipelineSteps(),

            const SizedBox(height: 16),

            // Powered By Footer Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.bolt,
                    size: 14,
                    color: AppColors.accent,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Pinecone Vector DB (TKPI Indonesia)',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPipelineSteps() {
    final currentStepIdx = _steps.indexWhere((s) => s['id'] == _activeStep);

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: List.generate(_steps.length, (index) {
        final step = _steps[index];
        final isCompleted = index < currentStepIdx || _displayedProgress >= 1.0;
        final isActive = index == currentStepIdx && _displayedProgress < 1.0;

        Color chipBg;
        Color contentColor;

        if (isCompleted) {
          chipBg = const Color(0xFF10B981); // Emerald green
          contentColor = Colors.white;
        } else if (isActive) {
          chipBg = AppColors.primary;
          contentColor = Colors.white;
        } else {
          chipBg = Colors.grey.shade100;
          contentColor = Colors.grey.shade500;
        }

        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: chipBg,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isCompleted
                    ? Icons.check_circle_rounded
                    : (step['icon'] as IconData),
                size: 14,
                color: contentColor,
              ),
              const SizedBox(width: 4),
              Text(
                step['label'] as String,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isActive || isCompleted ? FontWeight.bold : FontWeight.w500,
                  color: contentColor,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
