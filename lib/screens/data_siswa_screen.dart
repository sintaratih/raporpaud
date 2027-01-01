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
  String sortBy = 'Nama';
  bool sortAscending = true;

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

  // MENGAMBIL DATA SISWA DARI SUPABASE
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

      final operatorData = await supabase
          .from('operator_sekolah')
          .select('sekolah_id')
          .eq('user_id', user.id)
          .maybeSingle();

      if (operatorData == null ||
          operatorData['sekolah_id'] == null) {
        throw Exception(
          'Data sekolah operator tidak ditemukan.',
        );
      }

      final sekolahId = operatorData['sekolah_id'];

      final response = await supabase
          .from('siswa')
          .select(
            'id, nama_lengkap, nik, nis, nisn, tahun_masuk, tanggal_lahir, kelompok(nama_kelompok)',
          )
          .eq('sekolah_id', sekolahId)
          .order('nama_lengkap');

      final List<Map<String, String>> loadedStudents = [];

      for (final item in response) {
        final row = Map<String, dynamic>.from(item);

        final id = row['id'];
        if (id == null) continue;

        final nama = row['nama_lengkap']?.toString() ?? '';

        String namaKelompok = '-';
        final kelompokData = row['kelompok'];

        if (kelompokData is Map) {
          namaKelompok =
              kelompokData['nama_kelompok']?.toString() ?? '-';
        } else if (kelompokData is List &&
            kelompokData.isNotEmpty) {
          final dataKelompok = kelompokData.first;

          if (dataKelompok is Map) {
            namaKelompok =
                dataKelompok['nama_kelompok']?.toString() ?? '-';
          }
        }

        loadedStudents.add({
          'id': id.toString(),
          'nama': nama,
          'inisial': _buatInisial(nama),
          'nik': row['nik']?.toString() ?? '',
          'nis': row['nis']?.toString() ?? '',
          'nisn': row['nisn']?.toString() ?? '',
          'kelompok': namaKelompok,
          'tahun_masuk': row['tahun_masuk']?.toString() ?? '',
          'tanggal_lahir':
              row['tanggal_lahir']?.toString() ?? '',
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

  // MEMBUAT INISIAL NAMA SISWA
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

  // MENGUBAH JENIS SORTING
  void changeSorting(String value) {
    setState(() {
      if (sortBy == value) {
        sortAscending = !sortAscending;
      } else {
        sortBy = value;
        sortAscending = true;
      }
    });
  }

  // MEMBALIK URUTAN SORTING
  void toggleSortDirection() {
    setState(() {
      sortAscending = !sortAscending;
    });
  }

  // PROSES PENCARIAN DAN SORTING
  List<Map<String, String>> getFilteredStudents() {
    final result = students.where((student) {
      final nama = student['nama'] ?? '';

      return nama.toLowerCase().contains(
            searchQuery.trim().toLowerCase(),
          );
    }).toList();

    result.sort((a, b) {
      int comparison;

      switch (sortBy) {
        case 'Nama':
          comparison = (a['nama'] ?? '')
              .toLowerCase()
              .compareTo(
                (b['nama'] ?? '').toLowerCase(),
              );
          break;

        case 'NIS':
          final nisA = a['nis'] ?? '';
          final nisB = b['nis'] ?? '';

          final angkaA = int.tryParse(nisA);
          final angkaB = int.tryParse(nisB);

          if (angkaA != null && angkaB != null) {
            comparison = angkaA.compareTo(angkaB);

            if (comparison == 0) {
              comparison = nisA.compareTo(nisB);
            }
          } else {
            comparison = nisA.compareTo(nisB);
          }
          break;

        case 'Kelompok':
          comparison = (a['kelompok'] ?? '')
              .toLowerCase()
              .compareTo(
                (b['kelompok'] ?? '').toLowerCase(),
              );
          break;

        default:
          comparison = 0;
      }

      return sortAscending ? comparison : -comparison;
    });

    return result;
  }

  // TAMPILAN
  @override
  Widget build(BuildContext context) {
    final filteredStudents = getFilteredStudents();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // PENCARIAN SISWA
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
                  hintStyle: TextStyle(
                    color: warnaTeksSekunder,
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: warnaTeksSekunder,
                  ),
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

              const SizedBox(height: 16),

              // SORTING SISWA
              Row(
                children: [
                  Text(
                    'Urutkan Berdasarkan:',
                    style: TextStyle(
                      fontSize: 12,
                      color: warnaTeksSekunder,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ['Nama', 'NIS', 'Kelompok'].map((item) {
                          final selected = sortBy == item;

                          return Padding(
                            padding: const EdgeInsets.only(right: 7),
                            child: ChoiceChip(
                              label: Text(item),
                              selected: selected,
                              showCheckmark: false,
                              selectedColor:const Color(0xFF1765D9),
                              backgroundColor: warnaCard,
                              side: BorderSide(
                                color: selected
                                    ? const Color(0xFF1765D9)
                                    : warnaBorder,
                              ),
                              labelStyle: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : warnaTeks,
                                fontSize: 11,
                                fontWeight: selected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                              onSelected: (_) {
                                changeSorting(item);
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),

                  // TOMBOL ARAH SORTING
                  IconButton(
                    onPressed: toggleSortDirection,
                    tooltip: sortAscending
                        ? 'Urutan naik'
                        : 'Urutan turun',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      sortAscending
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_downward_rounded,
                      color: const Color(0xFF1765D9),
                      size: 21,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // JUMLAH SISWA
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Daftar Siswa (${filteredStudents.length})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: warnaTeks,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // DAFTAR SISWA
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
                                  style: TextStyle(
                                    color: warnaTeksSekunder,
                                  ),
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

                                    final kelompokA = student['kelompok'] =='Kelompok A';

                                    return Container(
                                      margin: const EdgeInsets.only(
                                        bottom: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: warnaCard,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: warnaBorder,
                                        ),
                                      ),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(14),
                                        onTap: () async {
                                          final hasil = await Navigator.push<Map<String, String>>(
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
                                                backgroundColor: const Color(
                                                  0xFFDCEAFF,
                                                ),
                                                child: Text(
                                                  student['inisial'] ??
                                                      '?',
                                                  style: const TextStyle(
                                                    color: Color(
                                                      0xFF1765D9,
                                                    ),
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),

                                              const SizedBox(width: 12),

                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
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
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: kelompokA
                                                      ? const Color(0xFF16A879)
                                                      .withValues(
                                                        alpha: 0.14,
                                                        )
                                                      : const Color(0xFFFF9D35)
                                                      .withValues(
                                                          alpha: 0.14,
                                                        ),
                                                  borderRadius: BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  student['kelompok'] ??
                                                      '-',
                                                  style: TextStyle(
                                                    fontSize: 9,
                                                    color: kelompokA
                                                        ? const Color(0xFF16A879)
                                                        : const Color(0xFFFF9D35)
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

      // TOMBOL TAMBAH SISWA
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

      // BOTTOM NAVBAR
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