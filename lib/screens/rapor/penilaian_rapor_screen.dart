import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../rapor_screen.dart';

const Color primaryBlue = Color(0xFF1765D9);

class PenilaianRaporScreen extends StatefulWidget {
  final Student student;
  final String year;
  final String semester;

  const PenilaianRaporScreen({
    super.key,
    required this.student,
    required this.year,
    required this.semester,
  });

  @override
  State<PenilaianRaporScreen> createState() =>
      _PenilaianRaporScreenState();
}

class _PenilaianRaporScreenState
    extends State<PenilaianRaporScreen> {
  final supabase = Supabase.instance.client;

  final List<String> aspects = [
    'Nilai Agama dan Budi Pekerti',
    'Jati Diri',
    'Sains, Teknologi, Rekayasa dan Seni',
  ];

  final Map<String, String> categories = {
    'MB': 'Mulai Berkembang',
    'BSH': 'Berkembang Sesuai Harapan',
    'BSB': 'Berkembang Sangat Baik',
  };

  late final Map<String, Map<String, TextEditingController>>
      descriptions = {
    for (final aspect in aspects)
      aspect: {
        for (final category in categories.keys)
          category: TextEditingController(),
      },
  };

  bool isLoading = true;
  bool isSaving = false;

  Color get warnaLatar =>
      Theme.of(context).scaffoldBackgroundColor;

  Color get warnaCard =>
      Theme.of(context).colorScheme.surface;

  Color get warnaTeks =>
      Theme.of(context).colorScheme.onSurface;

  Color get warnaSekunder =>
      Theme.of(context).colorScheme.onSurfaceVariant;

  Color get warnaBorder =>
      Theme.of(context).colorScheme.outlineVariant;

  @override
  void initState() {
    super.initState();
    loadExistingReport();
  }

  // MEMUAT PENILAIAN YANG SUDAH TERSIMPAN
  Future<void> loadExistingReport() async {
    try {
      final response = await supabase
          .from('penilaian_rapor')
          .select('deskripsi')
          .eq('siswa_id', widget.student.id)
          .eq('tahun_ajaran', widget.year)
          .eq('semester', widget.semester)
          .maybeSingle();

      if (response != null) {
        final savedDescriptions =
            response['deskripsi'];

        if (savedDescriptions is Map) {
          for (final aspect in aspects) {
            final aspectData = savedDescriptions[aspect];

            if (aspectData is Map) {
              for (final category in categories.keys) {
                descriptions[aspect]![category]!.text =
                    aspectData[category]?.toString() ?? '';
              }
            }
          }
        }
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat penilaian: $e'),
        ),
      );
    }

    if (!mounted) return;

    setState(() {
      isLoading = false;
    });
  }

  // MENYIMPAN PENILAIAN KE SUPABASE
  Future<void> saveReport() async {
    if (isSaving) return;

    // Memastikan semua deskripsi sudah diisi
    final complete = aspects.every((aspect) =>
        categories.keys.every((category) =>
            descriptions[aspect]![category]!
                .text.trim().isNotEmpty));

    if (!complete) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Silakan lengkapi semua deskripsi penilaian.',
          ),
        ),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final Map<String, dynamic> deskripsiData = {};

      for (final aspect in aspects) {
        deskripsiData[aspect] = {
          for (final category in categories.keys)
            category:
                descriptions[aspect]![category]!.text.trim(),
        };
      }

      await supabase.from('penilaian_rapor').upsert(
        {
          'siswa_id': widget.student.id,
          'tahun_ajaran': widget.year,
          'semester': widget.semester,
          'penilaian': {},
          'deskripsi': deskripsiData,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'siswa_id,tahun_ajaran,semester',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Penilaian berhasil disimpan.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan penilaian: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    for (final aspect in descriptions.values) {
      for (final controller in aspect.values) {
        controller.dispose();
      }
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaLatar,
      appBar: AppBar(
        backgroundColor: warnaLatar,
        elevation: 0,
        foregroundColor: warnaTeks,
        title: Text(
          'Penilaian Rapor',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: warnaTeks,
          ),
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // IDENTITAS SISWA
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: primaryBlue.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.student.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: primaryBlue,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'NIS: ${widget.student.nis}',
                          style: TextStyle(color: warnaTeks),
                        ),
                        Text(
                          'Kelompok: ${widget.student.group}',
                          style: TextStyle(color: warnaTeks),
                        ),
                        Text(
                          'Tahun Ajaran: ${widget.year}',
                          style: TextStyle(color: warnaTeks),
                        ),
                        Text(
                          widget.semester,
                          style: TextStyle(color: warnaTeks),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  Text(
                    'Isi Penilaian Perkembangan',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: warnaTeks,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    'Tuliskan deskripsi perkembangan anak pada setiap kategori.',
                    style: TextStyle(
                      fontSize: 12,
                      color: warnaSekunder,
                    ),
                  ),

                  const SizedBox(height: 15),

                  // FORM SETIAP ASPEK
                  ...List.generate(aspects.length, (index) {
                    final aspect = aspects[index];

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: warnaCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: warnaBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${index + 1}. $aspect',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: primaryBlue,
                            ),
                          ),

                          const SizedBox(height: 18),

                          ...categories.entries.map((entry) {
                            return buildCategoryField(
                              title: entry.value,
                              code: entry.key,
                              controller:
                                  descriptions[aspect]![entry.key]!,
                            );
                          }),
                        ],
                      ),
                    );
                  }),

                  const SizedBox(height: 5),

                  // TOMBOL SIMPAN
                  SizedBox(
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: isSaving ? null : saveReport,
                      icon: isSaving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        isSaving
                            ? 'Menyimpan...'
                            : 'Simpan Penilaian',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),
                ],
              ),
            ),
    );
  }

  // KATEGORI DAN KOLOM DESKRIPSI
  Widget buildCategoryField({
    required String title,
    required String code,
    required TextEditingController controller,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$title ($code)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: warnaTeks,
            ),
          ),

          const SizedBox(height: 8),

          TextField(
            controller: controller,
            maxLines: 3,
            minLines: 3,
            textCapitalization: TextCapitalization.sentences,
            style: TextStyle(
              fontSize: 13,
              color: warnaTeks,
            ),
            decoration: InputDecoration(
              hintText: 'Tuliskan perkembangan anak...',
              hintStyle: TextStyle(
                fontSize: 12,
                color: warnaSekunder,
              ),
              filled: true,
              fillColor: warnaLatar,
              contentPadding: const EdgeInsets.all(13),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: warnaBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: primaryBlue,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}