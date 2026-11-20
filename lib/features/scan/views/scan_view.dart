import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../providers/scan_provider.dart';
import '../models/scan_request_model.dart';
import '../../profile/providers/profile_provider.dart';
import '../../../routes/app_routes.dart';
import '../widgets/scan_progress_dialog.dart';

class ScanView extends ConsumerStatefulWidget {
  const ScanView({super.key});

  @override
  ConsumerState<ScanView> createState() => _ScanViewState();
}

class _ScanViewState extends ConsumerState<ScanView> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = false;
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _notesController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _onScanWithPhoto() async {
    String currentStep = 'extract';
    double currentProgress = 0.05;
    String currentMessage = 'Memulai analisis citra makanan...';

    StateSetter? dialogSetState;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          dialogSetState = setDialogState;
          return ScanProgressDialog(
            currentStep: currentStep,
            progress: currentProgress,
            message: currentMessage,
          );
        },
      ),
    );

    try {
      final response = await ref.read(scanProvider.notifier).analyzeFood(
        onProgress: (step, progress, message) {
          currentStep = step;
          currentProgress = progress;
          currentMessage = message;
          
          if (dialogSetState != null) {
            dialogSetState!(() {});
          }
        },
      );

      if (mounted) {
        Navigator.of(context).pop(); // Close progress dialog
      }

      if (response != null && mounted) {
        context.push(AppRoutes.scanResult, extra: response);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menganalisis. Pastikan foto sudah dipilih.')),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop(); // Close progress dialog
        
        // Check if it's API limit error
        if (e.toString().contains('API Key Gemini')) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('API Limit'),
              content: Text(e.toString().replaceAll('Exception: ', '')),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        } else if (e.toString().contains('not_food|')) {
          final messageParts = e.toString().split('not_food|');
          final message = messageParts.length > 1 ? messageParts[1] : 'Gambar ini bukan makanan.';
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              icon: const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 48),
              title: const Text('Bukan Makanan', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
              content: Text(message, textAlign: TextAlign.center),
              actions: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('OK, Mengerti'),
                  ),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: ${e.toString()}')),
          );
        }
      }
    }
  }

  void _onScanWithText() async {
    if (_descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan deskripsi makanan terlebih dahulu.')),
      );
      return;
    }

    String currentStep = 'extract';
    double currentProgress = 0.05;
    String currentMessage = 'Memulai analisis teks makanan...';

    StateSetter? dialogSetState;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          dialogSetState = setDialogState;
          return ScanProgressDialog(
            currentStep: currentStep,
            progress: currentProgress,
            message: currentMessage,
          );
        },
      ),
    );

    try {
      final response = await ref.read(scanProvider.notifier).analyzeFoodByText(
        onProgress: (step, progress, message) {
          currentStep = step;
          currentProgress = progress;
          currentMessage = message;
          
          if (dialogSetState != null) {
            dialogSetState!(() {});
          }
        },
      );

      if (mounted) {
        Navigator.of(context).pop(); // Close progress dialog
      }

      if (response != null && mounted) {
        context.push(AppRoutes.scanResult, extra: response);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menganalisis. Coba lagi nanti.')),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop(); // Close progress dialog
        
        if (e.toString().contains('API Key Gemini')) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('API Limit'),
              content: Text(e.toString().replaceAll('Exception: ', '')),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        } else if (e.toString().contains('not_food|')) {
          final messageParts = e.toString().split('not_food|');
          final message = messageParts.length > 1 ? messageParts[1] : 'Teks ini bukan makanan.';
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              icon: const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 48),
              title: const Text('Bukan Makanan', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
              content: Text(message, textAlign: TextAlign.center),
              actions: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('OK, Mengerti'),
                  ),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: ${e.toString()}')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(scanProvider);
    final notifier = ref.read(scanProvider.notifier);
    final profileState = ref.watch(profileProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        title: const Text('Scan Makanan', style: TextStyle(color: AppColors.white, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.white),
          onPressed: () {
            if (context.canPop()) context.pop();
          },
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.white,
          indicatorWeight: 3,
          labelColor: AppColors.white,
          unselectedLabelColor: AppColors.white.withOpacity(0.6),
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          tabs: const [
            Tab(icon: Icon(Icons.camera_alt), text: 'Foto Makanan'),
            Tab(icon: Icon(Icons.edit_note), text: 'Tulis Manual'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPhotoTab(state, notifier, profileState),
          _buildTextTab(state, notifier, profileState),
        ],
      ),
    );
  }

  Widget _buildProfileSelector(ScanRequestModel state, ScanNotifier notifier, profileState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Text('Makanan ini untuk: ', style: TextStyle(fontWeight: FontWeight.bold)),
            Icon(Icons.info_outline, size: 16, color: AppColors.textSecondary),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildProfileChip('Saya', Icons.pregnant_woman, state.targetProfileName, notifier),
              if (profileState.children.isNotEmpty)
                ...profileState.children.map((child) => Padding(
                  padding: const EdgeInsets.only(left: 8.0),
                  child: _buildProfileChip(child.name, Icons.child_care, state.targetProfileName, notifier),
                )),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPhotoTab(ScanRequestModel state, ScanNotifier notifier, profileState) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProfileSelector(state, notifier, profileState),
          const SizedBox(height: 24),
          _buildCameraBox(state, notifier),
          const SizedBox(height: 24),
          const Text('Tambah catatan (Opsional)', style: TextStyle(fontSize: 14)),
          const SizedBox(height: 8),
          TextField(
            controller: _notesController,
            maxLines: 3,
            maxLength: 200,
            onChanged: (val) => notifier.setNotes(val),
            decoration: InputDecoration(
              hintText: 'Contoh: Digoreng dengan sedikit minyak...',
              hintStyle: TextStyle(color: AppColors.textSecondary.withOpacity(0.5), fontSize: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.textSecondary.withOpacity(0.2)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _isLoading ? null : _onScanWithPhoto,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 56),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _isLoading
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: AppColors.white, strokeWidth: 2))
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.document_scanner),
                    SizedBox(width: 8),
                    Text('Scan Sekarang', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline, size: 12, color: AppColors.textSecondary),
                SizedBox(width: 4),
                Text('Foto dianalisis AI dan dihapus otomatis dalam 30 hari', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildTextTab(ScanRequestModel state, ScanNotifier notifier, profileState) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProfileSelector(state, notifier, profileState),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withOpacity(0.2)),
            ),
            child: const Row(
              children: [
                Icon(Icons.lightbulb_outline, color: AppColors.primary, size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Tulis nama makanan atau daftar bahan yang dikonsumsi. AI akan menganalisis gizi dan memberikan rekomendasi.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text('Deskripsi Makanan *', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextField(
            controller: _descriptionController,
            maxLines: 5,
            maxLength: 500,
            onChanged: (val) => notifier.setDescription(val),
            decoration: InputDecoration(
              hintText: 'Contoh: Nasi putih 1 piring, ayam goreng 1 potong paha, sayur bayam 1 mangkok, sambal terasi',
              hintStyle: TextStyle(color: AppColors.textSecondary.withOpacity(0.5), fontSize: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.textSecondary.withOpacity(0.2)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Catatan Tambahan (Opsional)', style: TextStyle(fontSize: 14)),
          const SizedBox(height: 8),
          TextField(
            maxLines: 3,
            maxLength: 200,
            onChanged: (val) => notifier.setNotes(val),
            decoration: InputDecoration(
              hintText: 'Contoh: Dimasak tanpa garam, porsi untuk anak...',
              hintStyle: TextStyle(color: AppColors.textSecondary.withOpacity(0.5), fontSize: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.textSecondary.withOpacity(0.2)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _isLoading ? null : _onScanWithText,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 56),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _isLoading
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: AppColors.white, strokeWidth: 2))
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.analytics),
                    SizedBox(width: 8),
                    Text('Analisis Gizi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.smart_toy_outlined, size: 12, color: AppColors.textSecondary),
                SizedBox(width: 4),
                Text('Dianalisis menggunakan AI & database TKPI Indonesia', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildProfileChip(String label, IconData icon, String selectedProfile, ScanNotifier notifier) {
    final isSelected = label == selectedProfile;
    return GestureDetector(
      onTap: () => notifier.setTargetProfile(label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? AppColors.primary : AppColors.textSecondary.withOpacity(0.3), width: isSelected ? 1.5 : 1),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: isSelected ? AppColors.primary : AppColors.textSecondary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? AppColors.primary : AppColors.textPrimary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraBox(state, ScanNotifier notifier) {
    return Container(
      width: double.infinity,
      height: 240,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.primary, width: 2, style: BorderStyle.solid),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          if (state.imagePath != null && state.imagePath!.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: double.infinity,
                height: double.infinity,
                child: Image.file(
                  File(state.imagePath!),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.camera_alt, color: AppColors.primary, size: 32),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => notifier.pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined, color: AppColors.primary, size: 18),
                    label: const Text('Kamera', style: TextStyle(color: AppColors.primary)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      backgroundColor: AppColors.white,
                    ),
                  ),
                  const SizedBox(width: 16),
                  OutlinedButton.icon(
                    onPressed: () => notifier.pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.image_outlined, color: AppColors.primary, size: 18),
                    label: const Text('Galeri', style: TextStyle(color: AppColors.primary)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      backgroundColor: AppColors.white,
                    ),
                  ),
                ],
              )
            ],
          )
        ],
      ),
    );
  }
}
