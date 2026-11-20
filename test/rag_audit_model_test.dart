import 'package:flutter_test/flutter_test.dart';
import 'package:gizilens/features/scan/models/scan_response_model.dart';

void main() {
  group('RAG Audit Model Tests', () {
    test('ScanResponseModel parses scanUuid and nutrients correctly', () {
      final Map<String, dynamic> compJson = {
        'detected_name': 'Ayam Goreng',
        'matched_name': 'Ayam goreng',
        'kode': 'TKPI-001',
        'kategori': 'Daging & unggas',
        'tipe_bahan': 'Olahan',
        'weight_grams': 100.0,
        'calories_kcal': 260.0,
        'protein_g': 20.0,
        'fat_g': 15.0,
        'carbs_g': 0.0,
        'rag_score': 1.45,
        'vector_score': 0.85,
        'bonus_leksikal': 0.60,
        'penalti_kategori': 0.0,
        'penalti_bentuk': 0.0,
      };

      final compItem = FoodCompositionItem.fromJson(compJson);
      expect(compItem.detectedName, equals('Ayam Goreng'));
      expect(compItem.matchedName, equals('Ayam goreng'));
      expect(compItem.ragScore, equals(1.45));
      expect(compItem.vectorScore, equals(0.85));

      final model = ScanResponseModel(
        foodName: 'Nasi Putih dan Ayam Goreng',
        portionDesc: '1 Porsi',
        suggestionNote: 'Sesuai dengan target AKG',
        recommendationStatus: 'DIANJURKAN',
        reasoning: 'Sesuai dengan target AKG',
        photoUrl: 'https://example.com/photo.jpg',
        imageName: 'soto.jpg',
        userNote: 'Makan siang 1 porsi',
        scanUuid: 'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
        scanTotalLatencyMs: 3450,
        calories: 450.0,
        caloriesAkg: 20,
        protein: 25.5,
        proteinAkg: 35,
        carbs: 55.0,
        carbsAkg: 25,
        fat: 12.0,
        fatAkg: 20,
        compositionDetails: [compItem],
        micronutrients: {},
      );

      expect(model.scanUuid, equals('a1b2c3d4-e5f6-7890-abcd-ef1234567890'));
      expect(model.scanTotalLatencyMs, equals(3450));
      expect(model.foodName, equals('Nasi Putih dan Ayam Goreng'));
      expect(model.calories, equals(450.0));
      expect(model.compositionDetails.length, equals(1));
      expect(model.compositionDetails[0].ragScore, equals(1.45));
    });

    test('Backward compatibility: ScanResponseModel works without scanUuid', () {
      final model = ScanResponseModel(
        foodName: 'Nasi',
        portionDesc: '1 Porsi',
        suggestionNote: 'Bagus',
        recommendationStatus: 'DIANJURKAN',
        reasoning: 'Bagus',
        calories: 200.0,
        caloriesAkg: 10,
        protein: 4.0,
        proteinAkg: 8,
        carbs: 45.0,
        carbsAkg: 20,
        fat: 0.5,
        fatAkg: 2,
        micronutrients: {},
      );

      expect(model.scanUuid, isNull);
      expect(model.foodName, equals('Nasi'));
    });
  });
}
