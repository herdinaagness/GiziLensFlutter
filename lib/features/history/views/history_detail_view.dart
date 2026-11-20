import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../routes/app_routes.dart';
import '../models/history_state.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/history_provider.dart';

class HistoryDetailView extends ConsumerStatefulWidget {
  final DailyMealItem meal;
  final String dateText;

  const HistoryDetailView({super.key, required this.meal, required this.dateText});

  @override
  ConsumerState<HistoryDetailView> createState() => _HistoryDetailViewState();
}

class _HistoryDetailViewState extends ConsumerState<HistoryDetailView> {
  bool _isDeleting = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        title: const Text('Riwayat Makan', style: TextStyle(color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.more_vert, color: AppColors.primary), onPressed: () {}),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDateNavigator(),
            const SizedBox(height: 24),
            _buildMealHeader(),
            _buildPhotoViewButton(),
            const SizedBox(height: 24),
            _buildRecommendationCard(),
            const SizedBox(height: 24),
            _buildCompositionSection(),
            const SizedBox(height: 24),
            _buildMacrosGrid(),
            const SizedBox(height: 24),
            _buildMicronutrientsSection(),
            const SizedBox(height: 24),
            _buildDailyAccumulationCard(),
            const SizedBox(height: 32),
            _buildBottomActions(),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoViewButton() {
    final photoUrl = widget.meal.photoUrl;

    return Container(
      margin: const EdgeInsets.only(top: 16),
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          _showPhotoViewerDialog(context, photoUrl, widget.meal.name);
        },
        icon: const Icon(Icons.image_outlined, color: Colors.white, size: 20),
        label: const Text(
          'Lihat Foto Makanan',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF13778C),
          padding: const EdgeInsets.symmetric(vertical: 14),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }

  void _showPhotoViewerDialog(BuildContext context, String? photoUrl, String foodName) {
    String? fullPhotoUrl = photoUrl;
    if (fullPhotoUrl != null && fullPhotoUrl.isNotEmpty) {
      if (!fullPhotoUrl.startsWith('http')) {
        String cleanPath = fullPhotoUrl.replaceAll(RegExp(r'^(public/|storage/|/)+'), '');
        fullPhotoUrl = 'https://be2-gizilens.maulanaap.my.id/storage/$cleanPath';
      } else if (fullPhotoUrl.contains('localhost')) {
        fullPhotoUrl = fullPhotoUrl.replaceAll('http://localhost', 'https://be2-gizilens.maulanaap.my.id');
      }
    }

    showDialog(
      context: context,
      builder: (modalContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  foodName,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const Text(
                                  'Foto Makanan Terhitung AI',
                                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                            onPressed: () => Navigator.pop(modalContext),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
                      child: Container(
                        constraints: const BoxConstraints(maxHeight: 380),
                        width: double.infinity,
                        color: Colors.black,
                        child: fullPhotoUrl != null && fullPhotoUrl.isNotEmpty
                            ? Image.network(
                                fullPhotoUrl,
                                fit: BoxFit.contain,
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return const SizedBox(
                                    height: 250,
                                    child: Center(
                                      child: CircularProgressIndicator(color: Colors.white),
                                    ),
                                  );
                                },
                                errorBuilder: (context, error, stackTrace) {
                                  return _buildPhotoFallback();
                                },
                              )
                            : _buildPhotoFallback(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPhotoFallback() {
    return Container(
      height: 240,
      width: double.infinity,
      color: Colors.grey.shade900,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.fastfood_rounded, size: 56, color: Colors.white54),
          SizedBox(height: 12),
          Text(
            'Foto makanan tidak tersedia atau diinput via deskripsi teks',
            style: TextStyle(color: Colors.white70, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDateNavigator() {
    final historyState = ref.watch(historyProvider);
    final currentIndex = historyState.meals.indexWhere((m) => m.id == widget.meal.id);
    final hasPrevious = currentIndex > 0;
    final hasNext = currentIndex >= 0 && currentIndex < historyState.meals.length - 1;

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.textSecondary.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: hasPrevious ? () {
                final previousMeal = historyState.meals[currentIndex - 1];
                context.pushReplacement(AppRoutes.historyDetail, extra: {
                  'meal': previousMeal,
                  'date': widget.dateText,
                });
              } : null,
              child: Icon(
                Icons.chevron_left, 
                color: hasPrevious ? AppColors.primary : AppColors.textSecondary.withOpacity(0.3), 
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Text(widget.dateText, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(width: 16),
            GestureDetector(
              onTap: hasNext ? () {
                final nextMeal = historyState.meals[currentIndex + 1];
                context.pushReplacement(AppRoutes.historyDetail, extra: {
                  'meal': nextMeal,
                  'date': widget.dateText,
                });
              } : null,
              child: Icon(
                Icons.chevron_right, 
                color: hasNext ? AppColors.primary : AppColors.textSecondary.withOpacity(0.3), 
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMealHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.meal.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.access_time, size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(widget.meal.time, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.lightBlue.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Column(
            children: [
              Text('${widget.meal.calories}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary)),
              const Text('kkal', style: TextStyle(fontSize: 10, color: AppColors.primary)),
            ],
          ),
        )
      ],
    );
  }

  Widget _buildRecommendationCard() {
    final isRecommended = widget.meal.recommendation.toLowerCase() == 'dianjurkan';
    final bgColor = isRecommended ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1);
    final iconColor = isRecommended ? Colors.green : Colors.orange;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isRecommended ? Colors.green.withOpacity(0.3) : Colors.orange.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(isRecommended ? Icons.check_circle : Icons.warning, color: iconColor, size: 20),
              const SizedBox(width: 8),
              Text(widget.meal.recommendation, style: TextStyle(color: iconColor, fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 8),
          Text(widget.meal.reason, style: TextStyle(color: iconColor.withOpacity(0.8), fontSize: 12, height: 1.4)),
        ],
      ),
    );
  }

  Widget _buildMacrosGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 2,
      children: [
        _buildMacroBox('Protein', '${widget.meal.protein}g', AppColors.primary),
        _buildMacroBox('Karbohidrat', '${widget.meal.carbs}g', AppColors.primary),
        _buildMacroBox('Lemak', '${widget.meal.fat}g', AppColors.primary),
      ],
    );
  }

  Widget _buildCompositionSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.textSecondary.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.list_alt, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Komposisi Makanan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Detail nutrisi per bahan makanan dari database TKPI',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          if (widget.meal.compositionDetails.isEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.orange, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Data komposisi makanan tidak tersedia untuk riwayat ini',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            ...widget.meal.compositionDetails.map((item) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.textSecondary.withOpacity(0.1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item.detectedName,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${item.weightGrams.toStringAsFixed(0)}g',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        if (item.ragScore != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE6F4F1),
                              border: Border.all(color: const Color(0xFF13778C), width: 0.8),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Skor: ${item.ragScore!.toStringAsFixed(3)}',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF13778C),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (item.matchedName != item.detectedName) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Dicocokkan dengan: ${item.matchedName}',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary.withOpacity(0.7),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                    // TKPI Metadata Tags
                    if (item.kode != null || item.category != null || item.origin != null || item.bdd != null || item.detectedCategory != null) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (item.detectedCategory != null && item.detectedCategory!.isNotEmpty)
                            _buildInfoBadge('Kemenkes: ${item.detectedCategory}', Colors.purple),
                          if (item.kode != null && item.kode!.isNotEmpty)
                            _buildInfoBadge('Kode: ${item.kode}', Colors.blueGrey),
                          if (item.category != null && item.category!.isNotEmpty)
                            _buildInfoBadge(item.category!, Colors.teal),
                          if (item.origin != null && item.origin!.isNotEmpty)
                            _buildInfoBadge('Asal: ${item.origin}', Colors.indigo),
                          if (item.materialType != null && item.materialType!.isNotEmpty)
                            _buildInfoBadge(item.materialType!, Colors.brown),
                          if (item.bdd != null)
                            _buildInfoBadge('BDD: ${item.bdd!.toStringAsFixed(0)}%', Colors.deepOrange),
                        ],
                      ),
                    ],
                    // Two-Tier Heuristic Scoring Formula Breakdown
                    if (item.vectorScore != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F8F8),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFB4DFD8), width: 0.8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Audit Scoring (Two-Tier Heuristic RAG):',
                              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Color(0xFF13778C)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'S_final = S_vec (${item.vectorScore!.toStringAsFixed(2)}) + B_lek (+${(item.bonusLeksikal ?? 0).toStringAsFixed(2)}) - P_kat (-${(item.penaltiKategori ?? 0).toStringAsFixed(2)}) - P_bntk (-${(item.penaltiBentuk ?? 0).toStringAsFixed(2)}) = ${item.ragScore?.toStringAsFixed(3) ?? '-'}',
                              style: const TextStyle(fontSize: 9, color: Color(0xFF2C5E67), fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (item.latinName != null && item.latinName!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Nama Latin: ${item.latinName}',
                        style: TextStyle(
                          fontSize: 10,
                          fontStyle: FontStyle.italic,
                          color: AppColors.textSecondary.withOpacity(0.8),
                        ),
                      ),
                    ],
                    if (item.notes != null && item.notes!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Ket: ${item.notes}',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary.withOpacity(0.8),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    // Makronutrien Inti
                    Row(
                      children: [
                        Expanded(child: _buildCompositionNutrient('Kalori', item.caloriesKcal.toStringAsFixed(1), 'kkal')),
                        Expanded(child: _buildCompositionNutrient('Protein', item.proteinG.toStringAsFixed(1), 'g')),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(child: _buildCompositionNutrient('Karbo', item.carbsG.toStringAsFixed(1), 'g')),
                        Expanded(child: _buildCompositionNutrient('Lemak', item.fatG.toStringAsFixed(1), 'g')),
                      ],
                    ),
                    // Mikronutrien & Komponen Tambahan
                    if (item.waterG > 0 || item.ironMg > 0 || item.calciumMg > 0 || item.fiberG > 0 || item.phosphorusMg > 0 || item.sodiumMg > 0 || item.potassiumMg > 0 || item.zincMg > 0 || item.copperMg > 0 || item.vitB1Mg > 0 || item.ashG > 0) ...[
                      const SizedBox(height: 8),
                      const Divider(height: 1, thickness: 0.5),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          if (item.waterG > 0) _buildCompositionNutrient('Air', item.waterG.toStringAsFixed(1), 'g'),
                          if (item.fiberG > 0) _buildCompositionNutrient('Serat', item.fiberG.toStringAsFixed(1), 'g'),
                          if (item.calciumMg > 0) _buildCompositionNutrient('Kalsium', item.calciumMg.toStringAsFixed(1), 'mg'),
                          if (item.phosphorusMg > 0) _buildCompositionNutrient('Fosfor', item.phosphorusMg.toStringAsFixed(1), 'mg'),
                          if (item.ironMg > 0) _buildCompositionNutrient('Besi', item.ironMg.toStringAsFixed(1), 'mg'),
                          if (item.sodiumMg > 0) _buildCompositionNutrient('Natrium', item.sodiumMg.toStringAsFixed(1), 'mg'),
                          if (item.potassiumMg > 0) _buildCompositionNutrient('Kalium', item.potassiumMg.toStringAsFixed(1), 'mg'),
                          if (item.copperMg > 0) _buildCompositionNutrient('Tembaga', item.copperMg.toStringAsFixed(2), 'mg'),
                          if (item.zincMg > 0) _buildCompositionNutrient('Seng', item.zincMg.toStringAsFixed(2), 'mg'),
                          if (item.vitB1Mg > 0) _buildCompositionNutrient('Vit B1', item.vitB1Mg.toStringAsFixed(2), 'mg'),
                          if (item.ashG > 0) _buildCompositionNutrient('Abu', item.ashG.toStringAsFixed(1), 'g'),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3), width: 0.5),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }

  Widget _buildMicronutrientsSection() {
    final meal = widget.meal;
    final List<({String label, String value, String unit})> items = [
      if (meal.iron > 0) (label: 'Zat Besi', value: meal.iron.toStringAsFixed(meal.iron >= 10 ? 1 : 2), unit: 'mg'),
      if (meal.calcium > 0) (label: 'Kalsium', value: meal.calcium.toStringAsFixed(1), unit: 'mg'),
      if (meal.phosphorus > 0) (label: 'Fosfor', value: meal.phosphorus.toStringAsFixed(1), unit: 'mg'),
      if (meal.sodium > 0) (label: 'Natrium', value: meal.sodium.toStringAsFixed(1), unit: 'mg'),
      if (meal.potassium > 0) (label: 'Kalium', value: meal.potassium.toStringAsFixed(1), unit: 'mg'),
      if (meal.zinc > 0) (label: 'Seng', value: meal.zinc.toStringAsFixed(2), unit: 'mg'),
      if (meal.copper > 0) (label: 'Tembaga', value: meal.copper.toStringAsFixed(2), unit: 'mg'),
      if (meal.vitB1 > 0) (label: 'Vit. B1', value: meal.vitB1.toStringAsFixed(2), unit: 'mg'),
      if (meal.fiber > 0) (label: 'Serat', value: meal.fiber.toStringAsFixed(1), unit: 'g'),
      if (meal.water > 0) (label: 'Kadar Air', value: meal.water.toStringAsFixed(1), unit: 'g'),
      if (meal.ash > 0) (label: 'Abu', value: meal.ash.toStringAsFixed(1), unit: 'g'),
      if (meal.bdd != null && meal.bdd! > 0) (label: 'BDD', value: meal.bdd!.toStringAsFixed(0), unit: '%'),
    ];

    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.textSecondary.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.science_outlined, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Mikronutrien & Mineral (TKPI)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Kandungan vitamin, mineral & elemen gizi lainnya',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 2.5,
              crossAxisSpacing: 12,
              mainAxisSpacing: 10,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final it = items[index];
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.textSecondary.withOpacity(0.1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      it.label,
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${it.value} ${it.unit}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCompositionNutrient(String label, String value, String unit) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 10,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          ' $unit',
          style: const TextStyle(
            fontSize: 9,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildMacroBox(String label, String value, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.textSecondary.withOpacity(0.2)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _buildDailyAccumulationCard() {
    // In real app, these values would come from the state, 
    // but here we mock it to match the UI.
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
          const Row(
            children: [
              Icon(Icons.insert_chart, size: 16, color: AppColors.primary),
              SizedBox(width: 8),
              Text('Nutrisi Harian Terkumpul', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 24),
          _buildAccumulationProgress('Kalori (Kkal)', 650, 1200),
          const SizedBox(height: 16),
          _buildAccumulationProgress('Protein (g)', 28, 45, color: Colors.green),
          const SizedBox(height: 16),
          _buildAccumulationProgress('Karbo (g)', 80, 150),
        ],
      ),
    );
  }

  Widget _buildAccumulationProgress(String label, int current, int target, {Color? color}) {
    final progressColor = color ?? AppColors.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 12)),
            Text('$current / $target', style: const TextStyle(fontSize: 12)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: current / target,
            minHeight: 6,
            backgroundColor: AppColors.white,
            valueColor: AlwaysStoppedAnimation<Color>(progressColor),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomActions() {
    return Column(
      children: [
        OutlinedButton(
          onPressed: () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Hapus Riwayat'),
                content: const Text('Apakah Anda yakin ingin menghapus riwayat makan ini?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Batal'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Hapus'),
                  ),
                ],
              ),
            );
            
            if (confirm == true) {
              setState(() { _isDeleting = true; });
              await ref.read(historyProvider.notifier).deleteHistory(widget.meal.id);
              if (!mounted) return;
              setState(() { _isDeleting = false; });
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Riwayat dihapus.')));
              context.pop();
            }
          },
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 50),
            side: const BorderSide(color: Colors.red),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _isDeleting 
            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.red)) 
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.delete_outline, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Hapus Riwayat', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                ],
              ),
        ),
      ],
    );
  }
}
