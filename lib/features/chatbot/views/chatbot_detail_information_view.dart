import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';

class ChatbotDetailInformationView extends StatelessWidget {
  const ChatbotDetailInformationView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF13778C),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Informasi Fitur Gizilens AI',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            _buildHeroHeader(context),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Bagaimana Gizilens AI Bekerja?'),
                  const SizedBox(height: 12),
                  _buildHowItWorksCard(),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Keunggulan Konteks Personal'),
                  const SizedBox(height: 12),
                  _buildFeaturesGrid(),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Contoh Pertanyaan Efektif'),
                  const SizedBox(height: 12),
                  _buildPromptExamplesCard(),
                  const SizedBox(height: 24),
                  _buildPrivacyFooterCard(),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF13778C), Color(0xFF0D5C75)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      padding: const EdgeInsets.only(left: 24, right: 24, bottom: 28, top: 12),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
            ),
            child: const Icon(
              Icons.smart_toy_rounded,
              color: Colors.white,
              size: 40,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Gizilens AI Assistant',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Asisten Medis Nutrisi & Pencegahan Stunting',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Didukung oleh DeepSeek AI Engine dan database nilai gizi TKPI Indonesia untuk memberikan rekomendasi medis yang sangat personal dan akurat.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: const Color(0xFF13778C),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildHowItWorksCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildProcessStep(
            number: '1',
            title: 'Pilih Konteks Subjek (Ibu / Anak)',
            description:
                'Gunakan dropdown pada header percakapan untuk memilih apakah Anda ingin berkonsultasi mengenai profil Ibu atau Anak Anda.',
            icon: Icons.person_search_rounded,
            iconColor: Colors.blue,
          ),
          const Divider(height: 24, thickness: 0.8),
          _buildProcessStep(
            number: '2',
            title: 'Sinkronisasi Data Real-Time',
            description:
                'Gizilens AI membaca seluruh data rekam asupan makanan (Food Log), riwayat alergi, serta grafik tumbuh kembang subjek secara otomatis.',
            icon: Icons.sync_rounded,
            iconColor: Colors.teal,
          ),
          const Divider(height: 24, thickness: 0.8),
          _buildProcessStep(
            number: '3',
            title: 'Analisis & Rekomendasi Presisi',
            description:
                'AI memberikan jawaban akurat berbasis Angka Kecukupan Gizi (AKG), pencegahan stunting, serta kecocokan bahan makanan lokal.',
            icon: Icons.health_and_safety_rounded,
            iconColor: Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildProcessStep({
    required String number,
    required String title,
    required String description,
    required IconData icon,
    required Color iconColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: iconColor, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturesGrid() {
    return Column(
      children: [
        _buildFeatureItem(
          icon: Icons.sync_alt_rounded,
          title: 'Switching Konteks Dinamis',
          description:
              'Dapat berpindah antara data riwayat Ibu dan Anak dalam satu percakapan tanpa kehilangan data konteks.',
          badge: 'Multi-Profile',
          accentColor: Colors.indigo,
        ),
        const SizedBox(height: 12),
        _buildFeatureItem(
          icon: Icons.restaurant_rounded,
          title: 'Integrasi Rekap Makanan Harian',
          description:
              'AI mengetahui persis apa yang Anda atau anak Anda makan hari ini dari hasil scan kamera dan pencatatan makanan.',
          badge: 'Live Log',
          accentColor: Colors.teal,
        ),
        const SizedBox(height: 12),
        _buildFeatureItem(
          icon: Icons.shield_rounded,
          title: 'Deteksi & Keamanan Alergi',
          description:
              'Secara otomatis memblokir rekomendasi bahan makanan pemicu alergi yang terdaftar pada profil kesehatan.',
          badge: 'Safety First',
          accentColor: Colors.deepOrange,
        ),
        const SizedBox(height: 12),
        _buildFeatureItem(
          icon: Icons.child_care_rounded,
          title: 'Spesialis Pencegahan Stunting',
          description:
              'Menganalisis kecukupan Protein Hewani, Kalsium, Zat Besi, dan Zinc harian untuk mengoptimalkan pertumbuhan balita.',
          badge: 'Stunting Shield',
          accentColor: Colors.green,
        ),
      ],
    );
  }

  Widget _buildFeatureItem({
    required IconData icon,
    required String title,
    required String description,
    required String badge,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withOpacity(0.12)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accentColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: accentColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badge,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: accentColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromptExamplesCard() {
    final examples = [
      'Tolong berikan rekapan makanan yang saya makan hari ini.',
      'Apakah asupan protein anak saya hari ini sudah mencukupi target AKG?',
      'Berikan ide menu MPASI 10 bulan yang tinggi zat besi dan kalsium.',
      'Menu apa yang aman untuk anak saya yang alergi terhadap telur?',
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.tips_and_updates_rounded, color: Colors.blue, size: 20),
              SizedBox(width: 8),
              Text(
                'Contoh Pertanyaan yang Bisa Diajukan:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...examples.map((ex) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('💬 ', style: TextStyle(fontSize: 12)),
                    Expanded(
                      child: Text(
                        '"$ex"',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textPrimary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildPrivacyFooterCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.green.withOpacity(0.2)),
      ),
      child: const Row(
        children: [
          Icon(Icons.verified_user_rounded, color: Colors.green, size: 24),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Seluruh data kesehatan dan riwayat nutrisi Anda dilindungi dengan enkripsi tinggi dan hanya digunakan untuk analisis rekomendasi gizi keluarga Anda.',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
