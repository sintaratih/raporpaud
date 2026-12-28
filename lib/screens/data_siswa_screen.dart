import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../widgets/bottom_navbar.dart';
import 'dashboard_screen.dart';
import 'siswa/form_siswa_screen.dart';
import 'siswa/detail_siswa_screen.dart';
import 'absensi/absensi_screen.dart';
import 'rapor_screen.dart';
import 'pengaturan_screen.dart';

class DataSiswaScreen extends StatefulWidget {
  const DataSiswaScreen({super.key});

  @override
  State<DataSiswaScreen> createState() => _DataSiswaScreenState();
}

class _DataSiswaScreenState extends State<DataSiswaScreen> {
  final supabase = Supabase.instance.client;

  String searchQuery = '';
  String selectedGroup = 'Semua';

  List<Map<String, String>> students = [];

  bool isLoading = true;
  String? errorMessage;

  Color get warnaTeks => Theme.of(context).colorScheme.onSurface;
  Color get warnaTeksSekunder => Theme.of(context).colorScheme.onSurfaceVariant;
  Color get warnaCard => Theme.of(context).cardColor;
  Color get warnaBorder => Theme.of(context).colorScheme.outlineVariant;

  @override
  void initState() {
    super.initState();
    loadStudents();
  }

  Future<void> loadStudents() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        throw Exception('Pengguna belum login.');
      }

      // Ambil sekolah milik operator yang sedang login.
      final operatorData = await supabase
          .from('operator_sekolah')
          .select('sekolah_id')
          .eq('user_id', user.id)
          .maybeSingle();

      if (operatorData == null || operatorData['sekolah_id'] == null) {
        throw Exception('Data sekolah operator tidak ditemukan.');
      }

      final sekolahId = operatorData['sekolah_id'];

      // Ambil siswa hanya dari sekolah operator.
      final response = await supabase
          .from('siswa')
          .select('id, nama_lengkap, nik, nis, nisn, tahun_masuk, tanggal_lahir, kelompok(nama_kelompok)')
          .eq('sekolah_id', sekolahId)
          .order('nama_lengkap');
      
      final sortedResponse = List<Map<String, dynamic>>.from(response);

      sortedResponse.sort((a, b) {
        final namaA = (a['nama_lengkap'] ?? '').toString().trim().toLowerCase();
        final namaB = (b['nama_lengkap'] ?? '').toString().trim().toLowerCase();

        return namaA.compareTo(namaB);
      });

      final List<Map<String, String>> loadedStudents = [];

      for (final item in sortedResponse) {
        final Map<String, dynamic> row =
            Map<String, dynamic>.from(item);

        final id = row['id'];
        if (id == null) continue;

        final nama = row['nama_lengkap'] is String
            ? row['nama_lengkap'] as String
            : '';

        String namaKelompok = '-';
        final kelompokData = row['kelompok'];

        if (kelompokData is Map) {
          final kelompok = Map<String, dynamic>.from(kelompokData);
          namaKelompok = kelompok['nama_kelompok'] is String
              ? kelompok['nama_kelompok'] as String
              : '-';
        } else if (kelompokData is List && kelompokData.isNotEmpty) {
          final dataKelompok = kelompokData.first;

          if (dataKelompok is Map) {
            final kelompok = Map<String, dynamic>.from(dataKelompok);
            namaKelompok = kelompok['nama_kelompok'] is String
                ? kelompok['nama_kelompok'] as String
                : '-';
          }
        }

        loadedStudents.add({
          'id': id is String ? id : '$id',
          'nama': nama,
          'inisial': _buatInisial(nama),
          'nik': row['nik'] is String ? row['nik'] as String : '',
          'nis': row['nis'] is String ? row['nis'] as String : '',
          'nisn': row['nisn'] is String ? row['nisn'] as String : '',
          'kelompok': namaKelompok,
          'tahun_masuk': row['tahun_masuk']?.toString() ?? '',
          'tanggal_lahir': row['tanggal_lahir']?.toString() ?? '',
        });
      }

      if (!mounted) return;

      setState(() {
        students = loadedStudents;
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Gagal mengambil data siswa: $e');

      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  String _buatInisial(String nama) {
    if (nama.trim().isEmpty) return '?';

    return nama
        .trim()
        .split(RegExp(r'\s+'))
        .map((kata) => kata[0])
        .take(2)
        .join()
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final filteredStudents = students.where((student) {
      final nama = student['nama'] ?? '';
      final kelompok = student['kelompok'] ?? '-';

      final matchesSearch = nama.toLowerCase().contains(searchQuery.toLowerCase());
      final matchesGroup = selectedGroup == 'Semua' || kelompok == selectedGroup;

      return matchesSearch && matchesGroup;
    }).toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                  });
                },
                style: TextStyle(color: warnaTeks),
                cursorColor: Theme.of(context).colorScheme.primary,
                decoration: InputDecoration(
                  hintText: 'Cari nama siswa',
                  hintStyle: TextStyle(color: warnaTeksSekunder),
                  prefixIcon: Icon(Icons.search, color: warnaTeksSekunder),
                  filled: true,
                  fillColor: warnaCard,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(color: warnaBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(color: warnaBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 15),

              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['Semua', 'Kelompok A', 'Kelompok B'].map((group) {
                    final selected = selectedGroup == group;

                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(group),
                        selected: selected,
                        selectedColor: const Color(0xFF1765D9),
                        backgroundColor: warnaCard,
                        side: BorderSide(color: warnaBorder),
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : warnaTeks,
                          fontSize: 11,
                        ),
                        onSelected: (_) {
                          setState(() {
                            selectedGroup = group;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 15),

              Expanded(
                child: isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF1765D9),
                        ),
                      )
                    : errorMessage != null
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: Colors.red,
                                  size: 40,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Gagal mengambil data siswa',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: warnaTeks,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: warnaTeksSekunder,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton(
                                  onPressed: loadStudents,
                                  child: const Text('Coba Lagi'),
                                ),
                              ],
                            ),
                          )
                        : filteredStudents.isEmpty
                            ? Center(
                                child: Text(
                                  'Data siswa tidak ditemukan',
                                  style: TextStyle(color: warnaTeksSekunder),
                                ),
                              )
                            : RefreshIndicator(
                                onRefresh: loadStudents,
                                child: ListView.builder(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  itemCount: filteredStudents.length,
                                  itemBuilder: (context, index) {
                                    final student = filteredStudents[index];
                                    final kelompokA = student['kelompok'] == 'Kelompok A';

                                    return Container(
                                      margin:
                                          const EdgeInsets.only(bottom: 10),
                                      decoration: BoxDecoration(
                                        color: warnaCard,
                                        borderRadius:
                                            BorderRadius.circular(14),
                                        border:
                                            Border.all(color: warnaBorder),
                                      ),
                                      child: InkWell(
                                        borderRadius:
                                            BorderRadius.circular(14),
                                        onTap: () async {
                                          final hasil =
                                              await Navigator.push< Map<String, String>>(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => DetailSiswaScreen(
                                                siswa: student,
                                              ),
                                            ),
                                          );

                                          if (hasil != null) {
                                            await loadStudents();
                                          }
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.all(13),
                                          child: Row(
                                            children: [
                                              CircleAvatar(
                                                backgroundColor:const Color(0xFFDCEAFF),
                                                child: Text(
                                                  student['inisial'] ?? '?',
                                                  style: const TextStyle(
                                                    color: Color(0xFF1765D9),
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      student['nama'] ?? '-',
                                                      style: TextStyle(
                                                        color: warnaTeks,
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                    Text(
                                                      'NIS: ${student['nis'] ?? '-'}',
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        color: warnaTeksSekunder,
                                                      ),
                                                    ),
                                                    Text(
                                                      'NISN: ${student['nisn'] ?? '-'}',
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        color: warnaTeksSekunder,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: kelompokA
                                                      ? const Color(0xFF16A879)
                                                          .withValues(alpha: 0.14)
                                                      : const Color(0xFFFF9D35)
                                                          .withValues(alpha: 0.14),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  student['kelompok'] ?? '-',
                                                  style: TextStyle(
                                                    fontSize: 9,
                                                    color: kelompokA
                                                        ? const Color(0xFF16A879)
                                                        : const Color(0xFFFF9D35),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
              ),
            ],
          ),
        ),
      ),

      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF1765D9),
        foregroundColor: Colors.white,
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const FormSiswaScreen(),
            ),
          );

          if (!mounted) return;

          await loadStudents();
        },
        child: const Icon(Icons.add),
      ),

      bottomNavigationBar: BottomNavBar(
        currentIndex: 1,
        onTap: (index) {
          if (index == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const DashboardScreen(),
              ),
            );
          } else if (index == 2) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const AbsensiScreen(),
              ),
            );
          } else if (index == 3) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const RaporScreen(),
              ),
            );
          } else if (index == 4) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const PengaturanPage(),
              ),
            );
          }
        },
      ),
    );
  }
}