class FoodCompositionItem {
  final String detectedName;
  final String matchedName;
  final String? kode;
  final String? latinName;
  final String? origin;
  final String? category;
  final String? materialType;
  final String? notes;
  final double? bdd;
  final double? ragScore;
  final double? vectorScore;
  final double weightGrams;
  final double caloriesKcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final double fiberG;
  final double ironMg;
  final double calciumMg;
  final double waterG;
  final double ashG;
  final double phosphorusMg;
  final double sodiumMg;
  final double potassiumMg;
  final double copperMg;
  final double zincMg;
  final double vitB1Mg;

  // Metadata Audit RAG & Landasan Taksonomi Kemenkes / FAO
  final String? detectedCategory;
  final String? detectedProcessing;
  final double? bonusLeksikal;
  final double? penaltiKategori;
  final double? penaltiBentuk;

  FoodCompositionItem({
    required this.detectedName,
    required this.matchedName,
    this.kode,
    this.latinName,
    this.origin,
    this.category,
    this.materialType,
    this.notes,
    this.bdd,
    this.ragScore,
    this.vectorScore,
    this.detectedCategory,
    this.detectedProcessing,
    this.bonusLeksikal,
    this.penaltiKategori,
    this.penaltiBentuk,
    required this.weightGrams,
    required this.caloriesKcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.fiberG,
    required this.ironMg,
    required this.calciumMg,
    this.waterG = 0.0,
    this.ashG = 0.0,
    this.phosphorusMg = 0.0,
    this.sodiumMg = 0.0,
    this.potassiumMg = 0.0,
    this.copperMg = 0.0,
    this.zincMg = 0.0,
    this.vitB1Mg = 0.0,
  });

  factory FoodCompositionItem.fromJson(Map<String, dynamic> json) {
    double parseNum(List<dynamic> values) {
      for (final v in values) {
        if (v != null && v != '') {
          final parsed = double.tryParse(v.toString());
          if (parsed != null) return parsed;
        }
      }
      return 0.0;
    }

    double? parseNullableNum(List<dynamic> values) {
      for (final v in values) {
        if (v != null && v != '') {
          final parsed = double.tryParse(v.toString());
          if (parsed != null) return parsed;
        }
      }
      return null;
    }

    return FoodCompositionItem(
      detectedName: json['detected_name']?.toString() ?? json['detected']?.toString() ?? '',
      matchedName: json['matched_name']?.toString() ?? json['matched']?.toString() ?? json['nama']?.toString() ?? json['Nama']?.toString() ?? '',
      kode: json['kode']?.toString() ?? json['Kode']?.toString(),
      latinName: json['nama_latin']?.toString() ?? json['Nama Latin']?.toString(),
      origin: json['asal']?.toString() ?? json['Asal']?.toString(),
      category: json['kategori']?.toString() ?? json['Kategori']?.toString(),
      materialType: json['tipe_bahan']?.toString() ?? json['Tipe Bahan']?.toString(),
      notes: json['keterangan']?.toString() ?? json['Keterangan']?.toString(),
      bdd: parseNullableNum([json['bdd_persen'], json['bdd'], json['BDD']]),
      ragScore: parseNullableNum([json['rag_score'], json['final_score'], json['score']]),
      vectorScore: parseNullableNum([json['vector_score']]),
      detectedCategory: json['detected_category']?.toString() ?? json['detected_kategori']?.toString(),
      detectedProcessing: json['detected_processing']?.toString() ?? json['detected_tipe_bahan']?.toString(),
      bonusLeksikal: parseNullableNum([json['bonus_leksikal'], json['bonus_score']]),
      penaltiKategori: parseNullableNum([json['penalti_kategori']]),
      penaltiBentuk: parseNullableNum([json['penalti_bentuk']]),
      weightGrams: parseNum([json['weight_grams'], json['berat']]),
      caloriesKcal: parseNum([json['calories_kcal'], json['kalori'], json['energi_kal'], json['Energy']]),
      proteinG: parseNum([json['protein_g'], json['protein'], json['Protein']]),
      fatG: parseNum([json['fat_g'], json['lemak'], json['lemak_g'], json['Fat']]),
      carbsG: parseNum([json['carbs_g'], json['karbohidrat'], json['karbohidrat_g'], json['CHO']]),
      fiberG: parseNum([json['fiber_g'], json['serat'], json['serat_g'], json['Fibre']]),
      ironMg: parseNum([json['iron_mg'], json['zat_besi'], json['besi_mg'], json['Fe']]),
      calciumMg: parseNum([json['calcium_mg'], json['kalsium'], json['kalsium_mg'], json['Ca']]),
      waterG: parseNum([json['water_g'], json['air'], json['air_g'], json['Water']]),
      ashG: parseNum([json['ash_g'], json['abu'], json['abu_g'], json['ASH']]),
      phosphorusMg: parseNum([json['phosphorus_mg'], json['fosfor'], json['fosfor_mg'], json['P']]),
      sodiumMg: parseNum([json['sodium_mg'], json['natrium'], json['natrium_mg'], json['Na']]),
      potassiumMg: parseNum([json['potassium_mg'], json['kalium'], json['kalium_mg'], json['K']]),
      copperMg: parseNum([json['copper_mg'], json['tembaga'], json['tembaga_mg'], json['Cu']]),
      zincMg: parseNum([json['zinc_mg'], json['seng'], json['seng_mg'], json['Zn']]),
      vitB1Mg: parseNum([json['vit_b1_mg'], json['vit_b1'], json['Vit. B1']]),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'detected_name': detectedName,
      'matched_name': matchedName,
      if (kode != null) 'kode': kode,
      if (latinName != null) 'nama_latin': latinName,
      if (origin != null) 'asal': origin,
      if (category != null) 'kategori': category,
      if (materialType != null) 'tipe_bahan': materialType,
      if (notes != null) 'keterangan': notes,
      if (bdd != null) 'bdd_persen': bdd,
      'rag_score': ragScore,
      'vector_score': vectorScore,
      if (detectedCategory != null) 'detected_category': detectedCategory,
      if (detectedProcessing != null) 'detected_processing': detectedProcessing,
      if (bonusLeksikal != null) 'bonus_leksikal': bonusLeksikal,
      if (penaltiKategori != null) 'penalti_kategori': penaltiKategori,
      if (penaltiBentuk != null) 'penalti_bentuk': penaltiBentuk,
      'weight_grams': weightGrams,
      'calories_kcal': caloriesKcal,
      'protein_g': proteinG,
      'fat_g': fatG,
      'carbs_g': carbsG,
      'fiber_g': fiberG,
      'iron_mg': ironMg,
      'calcium_mg': calciumMg,
      'water_g': waterG,
      'ash_g': ashG,
      'phosphorus_mg': phosphorusMg,
      'sodium_mg': sodiumMg,
      'potassium_mg': potassiumMg,
      'copper_mg': copperMg,
      'zinc_mg': zincMg,
      'vit_b1_mg': vitB1Mg,
    };
  }
}

class ScanResponseModel {
  final String foodName;
  final String portionDesc;
  final String suggestionNote;
  final String recommendationStatus;
  final String reasoning;
  final String? photoUrl;
  final String? imageName;
  final String? userNote;
  final String? scanUuid;
  final int? scanTotalLatencyMs;
  
  final double calories;
  final int caloriesAkg;
  final double protein;
  final int proteinAkg;
  final double carbs;
  final int carbsAkg;
  final double fat;
  final int fatAkg;

  // Nilai gizi tambahan dari TKPI
  final double water;
  final double fiber;
  final double iron;
  final double calcium;
  final double phosphorus;
  final double sodium;
  final double potassium;
  final double copper;
  final double zinc;
  final double vitB1;
  final double ash;
  final double? bdd;

  final Map<String, double> micronutrients;
  final List<FoodCompositionItem> compositionDetails;

  ScanResponseModel({
    required this.foodName,
    required this.portionDesc,
    required this.suggestionNote,
    required this.recommendationStatus,
    required this.reasoning,
    this.photoUrl,
    this.imageName,
    this.userNote,
    this.scanUuid,
    this.scanTotalLatencyMs,
    required this.calories,
    required this.caloriesAkg,
    required this.protein,
    required this.proteinAkg,
    required this.carbs,
    required this.carbsAkg,
    required this.fat,
    required this.fatAkg,
    this.water = 0.0,
    this.fiber = 0.0,
    this.iron = 0.0,
    this.calcium = 0.0,
    this.phosphorus = 0.0,
    this.sodium = 0.0,
    this.potassium = 0.0,
    this.copper = 0.0,
    this.zinc = 0.0,
    this.vitB1 = 0.0,
    this.ash = 0.0,
    this.bdd,
    required this.micronutrients,
    this.compositionDetails = const [],
  });
}
