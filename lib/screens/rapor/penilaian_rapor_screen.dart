
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../rapor_screen.dart';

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
    'Literasi',
    'Sains, Teknologi, Rekayasa dan Seni',
  ];

  final List<List<String>> indicators = [
    [
      'Mengenal dan melakukan ibadah sesuai agama',
      'Menunjukkan perilaku sopan kepada guru dan teman',
      'Mengenal perilaku baik dan buruk',
    ],
    [
      'Mengenal identitas diri',
      'Menunjukkan kemandirian',
      'Menjaga kebersihan dan kesehatan diri',
    ],
    [
      'Mengenal huruf dan bunyi',
      'Menyimak cerita sederhana',
      'Menyampaikan pendapat secara sederhana',
    ],
    [
      'Mengamati lingkungan sekitar',
      'Mengenal konsep angka dan bentuk',
      'Mengekspresikan diri melalui karya seni',
    ],
  ];

  final List<List<String>> values = List.generate(
    4,
    (_) => List.filled(3, 'Belum Diisi'),
  );

  final List<TextEditingController> descriptions =
      List.generate(4, (_) => TextEditingController());

  final List<String> choices = [
    'Belum Diisi',
    'BB',
    'MB',
    'BSH',
    'BSB',
  ];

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

  // Memuat penilaian yang sudah tersimpan.
  Future<void> loadExistingReport() async {
    try {
      final response = await supabase
          .from('penilaian_rapor')
          .select('penilaian, deskripsi')
          .eq('siswa_id', widget.student.id)
          .eq('tahun_ajaran', widget.year)
          .eq('semester', widget.semester)
          .maybeSingle();

      if (response != null) {
        final penilaian =
            Map<String, dynamic>.from(response['penilaian'] ?? {});

        final deskripsi =
            Map<String, dynamic>.from(response['deskripsi'] ?? {});

        for (int i = 0; i < aspects.length; i++) {
          final savedValues = penilaian[aspects[i]];

          if (savedValues is List) {
            for (int j = 0; j < 3 && j < savedValues.length; j++) {
              if (choices.contains(savedValues[j])) {
                values[i][j] = savedValues[j].toString();
              }
            }
          }

          descriptions[i].text =
              deskripsi[aspects[i]]?.toString() ?? '';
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

  // Menyimpan penilaian ke Supabase.
  Future<void> saveReport() async {
    final complete = values.every(
      (aspect) => aspect.every(
        (value) => value != 'Belum Diisi',
      ),
    );

    if (!complete) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Silakan lengkapi semua penilaian terlebih dahulu.',
          ),
        ),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final Map<String, dynamic> penilaianData = {};
      final Map<String, dynamic> deskripsiData = {};

      for (int i = 0; i < aspects.length; i++) {
        penilaianData[aspects[i]] = values[i];
        deskripsiData[aspects[i]] = descriptions[i].text.trim();
      }

      await supabase.from('penilaian_rapor').upsert(
        {
          'siswa_id': widget.student.id,
          'tahun_ajaran': widget.year,
          'semester': widget.semester,
          'penilaian': penilaianData,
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
    for (final controller in descriptions) {
      controller.dispose();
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
          ? const Center(child: CircularProgressIndicator())
          : ListView(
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
                  'Pilih capaian perkembangan sesuai hasil pengamatan anak.',
                  style: TextStyle(
                    fontSize: 12,
                    color: warnaSekunder,
                  ),
                ),

                const SizedBox(height: 15),

                // FORM SETIAP ASPEK
                ...List.generate(aspects.length, (index) {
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
                          '${index + 1}. ${aspects[index]}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: primaryBlue,
                          ),
                        ),

                        const SizedBox(height: 14),

                        ...List.generate(
                          indicators[index].length,
                          (i) {
                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: 13,
                              ),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    indicators[index][i],
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: warnaTeks,
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  DropdownButtonFormField<String>(
                                    value: values[index][i],
                                    isExpanded: true,
                                    dropdownColor: warnaCard,
                                    decoration: InputDecoration(
                                      filled: true,
                                      fillColor: warnaLatar,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(10),
                                        borderSide: BorderSide.none,
                                      ),
                                    ),
                                    items: choices.map((choice) {
                                      return DropdownMenuItem(
                                        value: choice,
                                        child: Text(
                                          choice,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: warnaTeks,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (value) {
                                      if (value == null) return;

                                      setState(() {
                                        values[index][i] = value;
                                      });
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),

                        Divider(color: warnaBorder),

                        Text(
                          'Deskripsi Perkembangan',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: warnaTeks,
                            fontSize: 13,
                          ),
                        ),

                        const SizedBox(height: 8),

                        TextField(
                          controller: descriptions[index],
                          maxLines: 3,
                          style: TextStyle(color: warnaTeks),
                          decoration: InputDecoration(
                            hintText: 'Tuliskan perkembangan anak...',
                            hintStyle: TextStyle(
                              fontSize: 12,
                              color: warnaSekunder,
                            ),
                            filled: true,
                            fillColor: warnaLatar,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                const SizedBox(height: 5),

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
    );
  }
}