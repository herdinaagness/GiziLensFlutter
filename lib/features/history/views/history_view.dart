import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../providers/history_provider.dart';
import '../models/history_state.dart';
import '../../../routes/app_routes.dart';
import '../../main/views/main_wrapper_screen.dart'; // To access bottomNavIndexProvider

import '../../profile/providers/profile_provider.dart';

class HistoryView extends ConsumerWidget {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(historyProvider);
    final notifier = ref.read(historyProvider.notifier);

    return DefaultTabController(
      key: ValueKey(state.selectedPeriod),
      length: 4,
      initialIndex: state.selectedPeriod.index,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.white,
          elevation: 0,
          title: const Text('Food History', style: TextStyle(color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.bold)),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.primary),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                ref.read(bottomNavIndexProvider.notifier).state = 0; // Go to Home
              }
            },
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
              tooltip: 'Perbarui Riwayat',
              onPressed: () {
                ref.read(historyProvider.notifier).fetchHistory();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Memperbarui data riwayat makanan...'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
            ),
          ],
        ),
        body: Column(
          children: [
            // Profile Context Selector Header Bar
            Consumer(
              builder: (context, ref, child) {
                final profileState = ref.watch(profileProvider);
                List<String> options = ['Saya'];
                for (var c in profileState.children) {
                  options.add(c.name);
                }

                final isMother = state.activeProfileName == 'Saya';

                return Container(
                  color: AppColors.white,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F9FA),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF13778C).withOpacity(0.3), width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: Color(0xFF13778C),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isMother ? Icons.pregnant_woman_rounded : Icons.face_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Tampilkan Riwayat Makanan Untuk:',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: options.contains(state.activeProfileName) ? state.activeProfileName : 'Saya',
                                  isDense: true,
                                  isExpanded: true,
                                  icon: const Icon(Icons.arrow_drop_down_circle_rounded, color: Color(0xFF13778C), size: 20),
                                  style: const TextStyle(
                                    color: Color(0xFF13778C),
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  items: options.map((String value) {
                                    final itemIsMother = value == 'Saya';
                                    return DropdownMenuItem<String>(
                                      value: value,
                                      child: Text(
                                        itemIsMother ? 'Saya (Ibu)' : '$value (Anak)',
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (newValue) {
                                    if (newValue != null) {
                                      notifier.setActiveProfile(newValue);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            Container(
              color: AppColors.white,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: TabBar(
                    indicator: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      color: AppColors.primary,
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    labelColor: Colors.white,
                    unselectedLabelColor: AppColors.textSecondary,
                    labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    unselectedLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                    onTap: (index) {
                      final periods = [
                        HistoryPeriod.daily,
                        HistoryPeriod.weekly,
                        HistoryPeriod.monthly,
                        HistoryPeriod.all,
                      ];
                      notifier.setPeriod(periods[index]);
                    },
                    tabs: const [
                      Tab(text: 'Harian'),
                      Tab(text: 'Mingguan'),
                      Tab(text: 'Bulanan'),
                      Tab(text: 'Semua'),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: state.isLoading 
              ? const Center(child: CircularProgressIndicator())
              : state.meals.isEmpty 
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history, size: 64, color: AppColors.textSecondary.withOpacity(0.5)),
                        const SizedBox(height: 16),
                        Text(
                          state.selectedPeriod == HistoryPeriod.daily 
                            ? 'Belum ada riwayat makan hari ini' 
                            : state.selectedPeriod == HistoryPeriod.weekly 
                              ? 'Belum ada riwayat makan minggu ini'
                              : state.selectedPeriod == HistoryPeriod.monthly
                                ? 'Belum ada riwayat makan bulan ini'
                                : 'Belum ada riwayat makan yang tercatat', 
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (state.selectedPeriod == HistoryPeriod.daily) ...[
                          _buildDatePicker(context, state, notifier),
                          const SizedBox(height: 32),
                        ],
                        Text(
                          state.selectedPeriod == HistoryPeriod.daily 
                            ? 'Ringkasan Gizi Hari Ini' 
                            : state.selectedPeriod == HistoryPeriod.weekly 
                              ? 'Ringkasan Gizi Minggu Ini'
                              : state.selectedPeriod == HistoryPeriod.monthly
                                ? 'Ringkasan Gizi Bulan Ini'
                                : 'Total Akumulasi Gizi', 
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),
                        _buildSummaryCard(state),
                        const SizedBox(height: 32),
                        const Text('Daftar Konsumsi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        ...state.meals.map((meal) => _buildMealCard(context, meal, state)),
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildDatePicker(BuildContext context, HistoryState state, HistoryNotifier notifier) {
    final now = DateTime.now();
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(state.dateText, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            IconButton(
              icon: const Icon(Icons.calendar_month, color: AppColors.primary, size: 24),
              onPressed: () async {
                final DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate: state.selectedDate,
                  firstDate: DateTime(2023),
                  lastDate: DateTime.now(),
                  locale: const Locale('id', 'ID'),
                  builder: (context, child) {
                    return Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: const ColorScheme.light(
                          primary: AppColors.primary,
                          onPrimary: AppColors.white,
                          onSurface: AppColors.textPrimary,
                        ),
                      ),
                      child: child!,
                    );
                  },
                );
                if (picked != null) {
                  notifier.selectCustomDate(picked);
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(5, (index) {
            final date = now.subtract(Duration(days: 4 - index));
            final dayName = DateFormat('E', 'id').format(date);
            final dayDate = DateFormat('d').format(date);
            final fullDate = DateFormat('EEEE, d MMMM yyyy', 'id').format(date);
            
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(left: index == 0 ? 0 : 8),
                child: _buildDayBox(dayName, dayDate, index, state.selectedDayIndex, notifier, fullDate),
              ),
            );
          }),
        )
      ],
    );
  }

  Widget _buildDayBox(String day, String date, int index, int selectedIndex, HistoryNotifier notifier, String fullDate) {
    final isSelected = index == selectedIndex;
    return GestureDetector(
      onTap: () => notifier.selectDay(index, fullDate),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.lightBlue.withOpacity(0.1) : AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSelected ? AppColors.primary : AppColors.textSecondary.withOpacity(0.2), width: isSelected ? 1.5 : 1),
        ),
        child: Column(
          children: [
            Text(day, style: TextStyle(fontSize: 12, color: isSelected ? AppColors.primary : AppColors.textSecondary)),
            const SizedBox(height: 4),
            Text(date, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isSelected ? AppColors.primary : AppColors.textPrimary)),
          ],
        ),
      ),
    );
  }

  Widget _buildMealCard(BuildContext context, DailyMealItem meal, HistoryState state) {
    return GestureDetector(
      onTap: () {
        context.push(AppRoutes.historyDetail, extra: {
          'meal': meal,
          'date': state.selectedPeriod == HistoryPeriod.all ? meal.time : state.dateText,
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.textSecondary.withOpacity(0.1)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFoodThumbnail(meal.photoUrl, size: 70),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(meal.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14))),
                      Text(meal.time, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text('${meal.calories} kkal', style: const TextStyle(color: Colors.blue, fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.lightBlue.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(meal.recommendation, style: const TextStyle(color: Colors.blue, fontSize: 10)),
                      )
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'P: ${meal.protein.toInt()}g   L: ${meal.fat.toInt()}g   K: ${meal.carbs.toInt()}g',
                    style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(HistoryState state) {
    if (state.selectedPeriod == HistoryPeriod.all) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.cyan.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.cyan.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Akumulasi Gizi',
                  style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold, fontSize: 15),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.teal.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${state.meals.length} Makanan',
                    style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildMetricTile(
                    label: 'Total Kalori',
                    value: '${state.summary.currentCalories}',
                    unit: 'kkal',
                    icon: Icons.local_fire_department_rounded,
                    iconColor: Colors.deepOrange,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildMetricTile(
                    label: 'Total Protein',
                    value: '${state.summary.currentProtein}',
                    unit: 'g',
                    icon: Icons.egg_alt_rounded,
                    iconColor: Colors.amber.shade800,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildMetricTile(
                    label: 'Total Karbo',
                    value: '${state.summary.currentCarbs}',
                    unit: 'g',
                    icon: Icons.grain_rounded,
                    iconColor: Colors.brown.shade600,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.cyan.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.cyan.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            state.selectedPeriod == HistoryPeriod.daily
                ? 'Daily Nutrition Summary'
                : (state.selectedPeriod == HistoryPeriod.weekly
                    ? 'Weekly Nutrition Summary (7 Hari)'
                    : 'Monthly Nutrition Summary (30 Hari)'),
            style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 24),
          _buildSummaryProgress('Calories', state.summary.currentCalories, state.summary.targetCalories, 'kcal'),
          const SizedBox(height: 16),
          _buildSummaryProgress('Protein', state.summary.currentProtein, state.summary.targetProtein, 'g'),
          const SizedBox(height: 16),
          _buildSummaryProgress('Carbs', state.summary.currentCarbs, state.summary.targetCarbs, 'g'),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required String unit,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.teal.withOpacity(0.15)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$value $unit',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryProgress(String label, int current, int target, String unit) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.teal)),
            Text('$current / $target $unit', style: const TextStyle(fontSize: 12, color: Colors.teal, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: current / target,
            minHeight: 6,
            backgroundColor: Colors.white,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.teal.shade700),
          ),
        ),
      ],
    );
  }

  Widget _buildFoodThumbnail(String? rawUrl, {double size = 70}) {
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
