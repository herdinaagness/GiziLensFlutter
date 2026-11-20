import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../models/scan_response_model.dart';
import '../../../routes/app_routes.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/scan_provider.dart';

class ScanResultView extends ConsumerStatefulWidget {
  final ScanResponseModel result;

  const ScanResultView({super.key, required this.result});

  @override
  ConsumerState<ScanResultView> createState() => _ScanResultViewState();
}

class _ScanResultViewState extends ConsumerState<ScanResultView> {
  bool _isSaving = false;

  Future<void> _onSave(BuildContext context) async {
    setState(() { _isSaving = true; });
    
    // Panggil fungsi simpan di provider
    await ref.read(scanProvider.notifier).saveToHistory(widget.result);
    
    if (!mounted) return;
    
    setState(() { _isSaving = false; });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Tersimpan! ${widget.result.foodName} (+${widget.result.calories} kkal)',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.grey.shade800,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.only(bottom: 24, left: 16, right: 16),
      ),
    );
    context.go(AppRoutes.dashboard);
  }

  void _onDiscard(BuildContext context) {
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        title: const Text('Hasil Analisis', style: TextStyle(color: AppColors.white, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(left: 24, right: 24, top: 24, bottom: 180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildFoodCard(),
                const SizedBox(height: 24),
                _buildRecommendationCard(),
                const SizedBox(height: 24),
                _buildCompositionSection(),
                const SizedBox(height: 24),
                _buildMacrosGrid(),
                const SizedBox(height: 16),
                _buildMicrosExpansion(),
              ],
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildBottomActions(context),
          ),
        ],
      ),
    );
  }

  Widget _buildFoodCard() {
    final scanState = ref.watch(scanProvider);
    final hasLocalImage = scanState.imagePath != null && scanState.imagePath!.isNotEmpty && File(scanState.imagePath!).existsSync();
    final hasRemoteImage = widget.result.photoUrl != null && widget.result.photoUrl!.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.textSecondary.withOpacity(0.1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: hasLocalImage
                  ? Image.file(File(scanState.imagePath!), fit: BoxFit.cover)
                  : (hasRemoteImage
                      ? Image.network(
                          widget.result.photoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.fastfood, color: AppColors.primary, size: 32),
                        )
                      : const Icon(Icons.fastfood, color: AppColors.primary, size: 32)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.result.foodName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.face, size: 12, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(child: Text('Untuk: ${ref.watch(scanProvider).targetProfileName}', style: const TextStyle(fontSize: 10, color: AppColors.textSecondary), overflow: TextOverflow.ellipsis)),
                  ],
                ),
                if (widget.result.imageName != null && widget.result.imageName!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.image_outlined, size: 12, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'File: ${widget.result.imageName}',
                          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
                if (widget.result.userNote != null && widget.result.userNote!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.edit_note, size: 12, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Catatan: "${widget.result.userNote}"',
                          style: const TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: AppColors.textSecondary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.lightBlue.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(widget.result.portionDesc, style: const TextStyle(fontSize: 10, color: Colors.blue), maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(widget.result.suggestionNote, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary), maxLines: 2, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildRecommendationCard() {
    final status = widget.result.recommendationStatus.toUpperCase();
    
    Color bgColor;
    Color iconColor;
    IconData icon;
    String label;

    if (status == 'DIANJURKAN') {
      bgColor = Colors.green.withOpacity(0.1);
      iconColor = Colors.green;
      icon = Icons.check_circle;
      label = 'Dianjurkan';
    } else if (status == 'PERHATIAN') {
      bgColor = Colors.orange.withOpacity(0.1);
      iconColor = Colors.orange;
      icon = Icons.priority_high;
      label = 'Perhatian';
    } else {
      bgColor = Colors.red.withOpacity(0.1);
      iconColor = Colors.red;
      icon = Icons.block;
      label = 'Hindari';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: iconColor.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 20),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(color: iconColor, fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 8),
          Text(widget.result.reasoning, style: TextStyle(color: iconColor.withOpacity(0.8), fontSize: 13, height: 1.4)),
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
      childAspectRatio: 1.2,
      children: [
        _buildMacroCard('Kalori', widget.result.calories.toStringAsFixed(0), 'kkal', widget.result.caloriesAkg, AppColors.primary),
        _buildMacroCard('Protein', widget.result.protein.toStringAsFixed(1), 'g', widget.result.proteinAkg, AppColors.primary),
        _buildMacroCard('Karbohidrat', widget.result.carbs.toStringAsFixed(1), 'g', widget.result.carbsAkg, AppColors.primary),
        _buildMacroCard('Lemak', widget.result.fat.toStringAsFixed(1), 'g', widget.result.fatAkg, AppColors.primary),
      ],
    );
  }

  Widget _buildMacroCard(String title, String value, String unit, int akg, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.textSecondary.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(unit, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('AKG:', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
              Text('$akg%', style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: akg / 100,
              minHeight: 4,
              backgroundColor: AppColors.textSecondary.withOpacity(0.1),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildMicrosExpansion() {
    final Map<String, ({double ref, String unit})> nutrientInfo = {
      'Zat Besi': (ref: 18.0, unit: 'mg'),
      'Kalsium': (ref: 1000.0, unit: 'mg'),
      'Fosfor': (ref: 700.0, unit: 'mg'),
      'Natrium': (ref: 2000.0, unit: 'mg'),
      'Kalium': (ref: 3500.0, unit: 'mg'),
      'Seng': (ref: 10.0, unit: 'mg'),
      'Tembaga': (ref: 0.9, unit: 'mg'),
      'Vitamin B1': (ref: 1.2, unit: 'mg'),
      'Serat': (ref: 30.0, unit: 'g'),
      'Air': (ref: 2000.0, unit: 'g'),
      'Abu': (ref: 10.0, unit: 'g'),
    };

    final activeMicros = widget.result.micronutrients.entries
        .where((entry) => entry.value > 0)
        .toList();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.textSecondary.withOpacity(0.2)),
      ),
      child: ExpansionTile(
        title: const Text('Lihat mikronutrien & mineral lengkap (TKPI)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        shape: const Border(),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: activeMicros.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('Tidak ada data mikronutrien tambahan', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  )
                : Column(
                    children: activeMicros.map((entry) {
                      final info = nutrientInfo[entry.key] ?? (ref: 100.0, unit: 'mg');
                      final percent = (entry.value / info.ref * 100).clamp(0, 100).toDouble();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(entry.key, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                Text(
                                  '${entry.value >= 10 ? entry.value.toStringAsFixed(1) : entry.value.toStringAsFixed(2)} ${info.unit}',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: LinearProgressIndicator(
                                value: percent / 100,
                                minHeight: 4,
                                backgroundColor: AppColors.textSecondary.withOpacity(0.1),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  percent >= 50 ? Colors.green : AppColors.primary,
                                ),
                              ),
                            )
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          )
        ],
      ),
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
          if (widget.result.compositionDetails.isEmpty) ...[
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
                      'Data komposisi makanan tidak tersedia untuk hasil analisis ini',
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
            ...widget.result.compositionDetails.map((item) {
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
                        Text(
                          '${item.weightGrams.toStringAsFixed(0)}g',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const Spacer(),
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

  Widget _buildBottomActions(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ElevatedButton(
            onPressed: () => _onSave(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _isSaving 
              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check, color: AppColors.white),
                    SizedBox(width: 8),
                    Text('Ya, Saya Makan Ini', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.white)),
                  ],
                ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => _onDiscard(context),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              side: const BorderSide(color: Colors.red),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.close, color: Colors.red),
                SizedBox(width: 8),
                Text('Saya Tidak Makan Ini', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Informasi gizi adalah estimasi dan dapat bervariasi berdasarkan bahan spesifik.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 8, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
