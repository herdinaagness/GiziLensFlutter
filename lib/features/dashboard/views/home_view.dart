import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../main/views/main_wrapper_screen.dart';
import '../../../routes/app_routes.dart';
import '../../history/models/history_state.dart';
import '../models/dashboard_state.dart';
import '../providers/dashboard_provider.dart';
import '../../profile/providers/profile_provider.dart';
import '../../profile/widgets/add_child_dialog.dart';

class HomeView extends ConsumerWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context, state),
            _buildProfileChips(context, ref, state),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  _buildNutritionCard(state),
                  const SizedBox(height: 24),
                  _buildScanButton(ref),
                  const SizedBox(height: 24),
                  _buildMenuGrid(context, ref),
                  const SizedBox(height: 32),
                  _buildHistoryHeader(ref),
                  const SizedBox(height: 16),
                  if (state.recentMeals.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.textSecondary.withOpacity(0.1)),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.restaurant_outlined, size: 36, color: AppColors.textSecondary.withOpacity(0.4)),
                          const SizedBox(height: 8),
                          const Text(
                            'Belum ada riwayat makan',
                            style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSecondary, fontSize: 13),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Mulai pindai makanan Anda untuk mencatat asupan gizi harian',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  else
                    ...state.recentMeals.take(2).map((meal) => _buildRecentMeal(context, meal)),
                  const SizedBox(height: 100), // padding for bottom nav
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, state) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 60, left: 24, right: 24, bottom: 24),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo, ${state.userName} 👋',
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                state.currentDate,
                style: TextStyle(
                  color: AppColors.white.withOpacity(0.8),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          GestureDetector(
            onTap: () => context.push(AppRoutes.weeklyRecap),
            child: Stack(

              children: [
                const Icon(Icons.assessment, color: AppColors.white, size: 28),
                Positioned(
                  right: 2,
                  top: 2,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildProfileChips(BuildContext context, WidgetRef ref, DashboardState state) {
    final profileState = ref.watch(profileProvider);
    
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(left: 24, right: 24, top: 24, bottom: 8),
      child: Row(
        children: [
          _buildChip(
            'Saya', 
            state.activeProfileName == 'Saya', 
            Icons.pregnant_woman,
            onTap: () => ref.read(dashboardProvider.notifier).setActiveProfile('Saya'),
          ),
          ...profileState.children.map((child) => Padding(
            padding: const EdgeInsets.only(left: 8.0),
            child: _buildChip(
              child.name, 
              state.activeProfileName == child.name, 
              Icons.face,
              onTap: () => ref.read(dashboardProvider.notifier).setActiveProfile(child.name),
            ),
          )),
          const SizedBox(width: 8),
          _buildChip(
            '+ Tambah Profil', 
            false, 
            null, 
            isDashed: true,
            onTap: () => AddChildDialog.show(context, ref),
          ),

        ],
      ),
    );
  }

  Widget _buildChip(String label, bool isSelected, IconData? icon, {bool isDashed = false, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.textSecondary.withOpacity(0.3),
          ),
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: isSelected ? AppColors.white : AppColors.textSecondary),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? AppColors.white : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutritionCard(DashboardState state) {
    if (state.isLoading) {
      return Container(
        height: 350,
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    return _NutritionCardWidget(state: state);
  }

  Widget _buildScanButton(WidgetRef ref) {
    return ElevatedButton(
      onPressed: () {
        ref.read(bottomNavIndexProvider.notifier).state = 2;
      },
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.camera_alt),
          SizedBox(width: 8),
          Text('Scan Makanan Sekarang', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildMenuGrid(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Expanded(
          child: Column(
            children: [
              _buildMenuItem(Icons.bar_chart, 'Grafik Gizi', Colors.blue.withOpacity(0.1), Colors.blue, onTap: () => context.push(AppRoutes.nutritionGraph)),
              const SizedBox(height: 16),
              _buildMenuItem(Icons.history, 'Riwayat Makan', AppColors.white, AppColors.textSecondary, hasBorder: true, onTap: () => ref.read(bottomNavIndexProvider.notifier).state = 1),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            children: [
              _buildMenuItem(Icons.trending_up, 'Tumbuh Kembang', Colors.cyan.withOpacity(0.1), Colors.cyan, onTap: () => ref.read(bottomNavIndexProvider.notifier).state = 3),
              const SizedBox(height: 16),
              _buildMenuItem(Icons.chat_bubble_outline, 'Gizilens AI', AppColors.white, Colors.orange, hasBorder: true, onTap: () => context.push(AppRoutes.chatbot)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMenuItem(IconData icon, String title, Color bgColor, Color iconColor, {bool hasBorder = false, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: hasBorder ? Border.all(color: AppColors.textSecondary.withOpacity(0.2)) : null,
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryHeader(WidgetRef ref) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text('Terakhir Makan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        GestureDetector(
          onTap: () => ref.read(bottomNavIndexProvider.notifier).state = 1,
          child: const Text('Lihat Semua', style: TextStyle(color: AppColors.primary, fontSize: 12)),
        )
      ],
    );
  }

  Widget _buildRecentMeal(BuildContext context, FoodHistoryItem meal) {
    return GestureDetector(
      onTap: () {
        context.push(AppRoutes.historyDetail, extra: {
          'meal': DailyMealItem(
            id: meal.id,
            name: meal.name,
            time: meal.time,
            calories: meal.calories,
            recommendation: meal.recommendation,
            protein: meal.protein,
            fat: meal.fat,
            carbs: meal.carbs,
            fiber: meal.fiber,
            reason: meal.reason,
            photoUrl: meal.imagePath,
            compositionDetails: meal.compositionDetails,
          ),
          'date': meal.time.contains(',') ? meal.time.split(',').first.trim() : 'Hari Ini',
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.textSecondary.withOpacity(0.1)),
        ),
        child: Row(
          children: [
            _buildFoodThumbnail(meal.imagePath, size: 60),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(meal.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('${meal.time} • ${meal.calories} kkal', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle, size: 12, color: Colors.green),
                  SizedBox(width: 4),
                  Text('Tersimpan', style: TextStyle(fontSize: 10, color: Colors.green, fontWeight: FontWeight.w600)),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildFoodThumbnail(String? rawUrl, {double size = 60}) {
    String? fullUrl = rawUrl;
    if (fullUrl != null && fullUrl.isNotEmpty) {
      if (!fullUrl.startsWith('http')) {
        String cleanPath = fullUrl.replaceAll(RegExp(r'^(public/|storage/|/)+'), '');
        fullUrl = 'https://be2-gizilens.maulanaap.my.id/storage/$cleanPath';
      } else if (fullUrl.contains('localhost')) {
        fullUrl = fullUrl.replaceAll('http://localhost', 'https://be2-gizilens.maulanaap.my.id');
      }
    }

    if (fullUrl == null || fullUrl.isEmpty) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.secondary.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.fastfood_rounded, color: AppColors.primary, size: 28),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.secondary.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          fullUrl,
          fit: BoxFit.cover,
          cacheWidth: 150,
          cacheHeight: 150,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return const Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return Container(
              color: AppColors.secondary.withOpacity(0.5),
              child: const Icon(Icons.fastfood_rounded, color: AppColors.primary, size: 28),
            );
          },
        ),
      ),
    );
  }
}

class _NutritionCardWidget extends StatefulWidget {
  final DashboardState state;
  const _NutritionCardWidget({required this.state});

  @override
  State<_NutritionCardWidget> createState() => _NutritionCardWidgetState();
}

class _NutritionCardWidgetState extends State<_NutritionCardWidget> {
  String selectedNutrient = 'kkal';

  Widget _buildLinearProgress(String title, double percentage, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Stack(
          children: [
            Container(
              height: 8,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            FractionallySizedBox(
              widthFactor: percentage.clamp(0.0, 1.0),
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    
    final nutrients = ['kkal', 'Karbohidrat', 'Protein', 'Lemak'];
    
    double mainPercentage = 0;
    String mainTitle = 'Kalori';
    Color mainColor = AppColors.primary;
    String mainValueText = '';
    
    if (selectedNutrient == 'kkal') {
      mainPercentage = state.caloryPercentage;
      mainTitle = 'Kalori';
      mainColor = AppColors.primary;
      mainValueText = '${state.currentCalories} / ${state.targetCalories} kkal';
    } else if (selectedNutrient == 'Karbohidrat') {
      mainPercentage = state.carbsPercentage;
      mainTitle = 'Karbohidrat';
      mainColor = Colors.orange;
      mainValueText = '${(state.carbsPercentage * (state.activeProfileName == 'Saya' ? 300 : 150)).round()} / ${state.activeProfileName == 'Saya' ? 300 : 150} g';
    } else if (selectedNutrient == 'Protein') {
      mainPercentage = state.proteinPercentage;
      mainTitle = 'Protein';
      mainColor = Colors.teal;
      mainValueText = '${(state.proteinPercentage * (state.activeProfileName == 'Saya' ? 75 : 40)).round()} / ${state.activeProfileName == 'Saya' ? 75 : 40} g';
    } else if (selectedNutrient == 'Lemak') {
      mainPercentage = state.fatPercentage;
      mainTitle = 'Lemak';
      mainColor = Colors.redAccent;
      mainValueText = '${(state.fatPercentage * (state.activeProfileName == 'Saya' ? 60 : 35)).round()} / ${state.activeProfileName == 'Saya' ? 60 : 35} g';
    }

    List<Widget> subNutrients = [];
    if (selectedNutrient != 'kkal') subNutrients.add(_buildLinearProgress('Kalori', state.caloryPercentage, AppColors.primary));
    if (selectedNutrient != 'Karbohidrat') subNutrients.add(_buildLinearProgress('Karbohidrat', state.carbsPercentage, Colors.orange));
    if (selectedNutrient != 'Protein') subNutrients.add(_buildLinearProgress('Protein', state.proteinPercentage, Colors.teal));
    if (selectedNutrient != 'Lemak') subNutrients.add(_buildLinearProgress('Lemak', state.fatPercentage, Colors.redAccent));

    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmallScreen = constraints.maxWidth < 350;
        
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Asupan Gizi Hari Ini', 
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  DropdownButton<String>(
                    value: selectedNutrient,
                    underline: const SizedBox(),
                    icon: const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
                    isDense: true,
                    items: nutrients.map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      if (newValue != null) {
                        setState(() {
                          selectedNutrient = newValue;
                        });
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: constraints.maxWidth * 0.35 > 150 ? 150 : constraints.maxWidth * 0.35 < 100 ? 100 : constraints.maxWidth * 0.35,
                    height: constraints.maxWidth * 0.35 > 150 ? 150 : constraints.maxWidth * 0.35 < 100 ? 100 : constraints.maxWidth * 0.35,
                    child: CircularProgressIndicator(
                      value: mainPercentage,
                      strokeWidth: 10,
                      backgroundColor: AppColors.textSecondary.withOpacity(0.1),
                      valueColor: AlwaysStoppedAnimation<Color>(mainColor),
                    ),
                  ),
                  Column(
                    children: [
                      Text(
                        '${(mainPercentage * 100).toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: constraints.maxWidth < 300 ? 20 : 24, 
                          fontWeight: FontWeight.bold
                        ),
                      ),
                      Text(mainTitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                mainValueText,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 32),
              if (isSmallScreen) ...[
                // Column for very small screens
                for (int i = 0; i < subNutrients.length; i++) ...[
                  subNutrients[i],
                  if (i < subNutrients.length - 1) const SizedBox(height: 16),
                ],
              ] else ...[
                // Grid/Row for standard screens
                Row(
                  children: [
                    if (subNutrients.isNotEmpty) Expanded(child: subNutrients[0]),
                    const SizedBox(width: 16),
                    if (subNutrients.length > 1) Expanded(child: subNutrients[1]) else const Expanded(child: SizedBox()),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (subNutrients.length > 2) Expanded(child: subNutrients[2]),
                    const SizedBox(width: 16),
                    const Expanded(child: SizedBox()), // Kosong untuk penyeimbang grid
                  ],
                ),
              ],
            ],
          ),
        );
      }
    );
  }
}
