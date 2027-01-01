import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../widgets/bottom_navbar.dart';
import 'dashboard_screen.dart';
import 'data_siswa_screen.dart';
import 'absensi/absensi_screen.dart';
import 'pengaturan_screen.dart';
import 'rapor/penilaian_rapor_screen.dart';

const Color primaryBlue = Color(0xFF1765D9);

class Student {
  final String id;
  final String name;
  final String nis;
  final String group;

  Student({
    required this.id,
    required this.name,
    required this.nis,
    required this.group,
  });
}

class RaporScreen extends StatefulWidget {
  const RaporScreen({super.key});

  @override
  State<RaporScreen> createState() => _RaporScreenState();
}

class _RaporScreenState extends State<RaporScreen> {
  final supabase = Supabase.instance.client;

  String selectedYear = '2026/2027';
  String selectedSemester = 'Semester 1';

  String namaSekolah = 'PAUD';
  String? sekolahId;

  List<Student> students = [];
  Map<String, bool> reportStatus = {};

  bool isLoading = true;
  String? errorMessage;

  Color get warnaLatar => Theme.of(context).scaffoldBackgroundColor;
  Color get warnaCard => Theme.of(context).colorScheme.surface;
  Color get warnaTeks => Theme.of(context).colorScheme.onSurface;
  Color get warnaSekunder => Theme.of(context).colorScheme.onSurfaceVariant;
  Color get warnaBorder => Theme.of(context).colorScheme.outlineVariant;

  @override
  void initState() {
    super.initState();
    loadStudents();
  }

  // MENGAMBIL DATA SEKOLAH DAN SISWA BERDASARKAN AKUN OPERATOR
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
        throw Exception('Silakan login terlebih dahulu.');
      }

      final operatorData = await supabase
          .from('operator_sekolah')
          .select('sekolah_id')
          .eq('user_id', user.id)
          .maybeSingle();

      if (operatorData == null) {
        throw Exception(
          'Data operator tidak ditemukan. Periksa tabel operator_sekolah.',
        );
      }

      sekolahId = operatorData['sekolah_id'].toString();

      final sekolahData = await supabase
          .from('sekolah')
          .select('nama_sekolah')
          .eq('id', sekolahId!)
          .maybeSingle();

      if (sekolahData == null) {
        throw Exception(
          'Data sekolah tidak ditemukan. Periksa tabel sekolah.',
        );
      }

      namaSekolah =
          sekolahData['nama_sekolah']?.toString() ?? 'PAUD';

      final response = await supabase
          .from('siswa')
          .select('id, nama_lengkap, nis, kelompok(nama_kelompok)')
          .eq('sekolah_id', sekolahId!)
          .order('nama_lengkap', ascending: true);

      students = response.map<Student>((row) {
        final kelompok = row['kelompok'];

        return Student(
          id: row['id'].toString(),
          name: row['nama_lengkap']?.toString() ?? '',
          nis: row['nis']?.toString() ?? '-',
          group: kelompok is Map
              ? kelompok['nama_kelompok']?.toString() ?? '-'
              : '-',
        );
      }).toList();

      await loadReportStatus();

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  // MENGECEK STATUS RAPOR DARI SUPABASE
  Future<void> loadReportStatus() async {
    reportStatus.clear();

    if (students.isEmpty) return;

    final studentIds = students.map((student) => student.id).toList();

    final response = await supabase
        .from('penilaian_rapor')
        .select('siswa_id')
        .eq('tahun_ajaran', selectedYear)
        .eq('semester', selectedSemester)
        .inFilter('siswa_id', studentIds);

    for (final row in response) {
      reportStatus[row['siswa_id'].toString()] = true;
    }
  }

  // MENGGANTI TAHUN AJARAN ATAU SEMESTER
  Future<void> changePeriod() async {
    try {
      await loadReportStatus();

      if (!mounted) return;

      setState(() {});
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat status rapor: $e'),
        ),
      );
    }
  }

  // NAVIGASI BOTTOM NAVBAR
  void navigateToPage(int index) {
    Widget? page;

    switch (index) {
      case 0:
        page = const DashboardScreen();
        break;
      case 1:
        page = const DataSiswaScreen();
        break;
      case 2:
        page = const AbsensiScreen();
        break;
      case 3:
        return;
      case 4:
        page = const PengaturanPage();
        break;
    }

    if (page == null) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => page!),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaLatar,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: loadStudents,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // HEADER
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: warnaCard,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      color: primaryBlue,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'RaporPAUD',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: warnaTeks,
                        ),
                      ),
                      Text(
                        namaSekolah,
                        style: TextStyle(
                          fontSize: 12,
                          color: warnaSekunder,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 25),

              const Text(
                'Kelola Rapor Siswa',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: primaryBlue,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                'Pilih periode untuk melihat dan mengisi rapor siswa',
                style: TextStyle(
                  fontSize: 14,
                  color: warnaSekunder,
                ),
              ),

              const SizedBox(height: 22),

              // FILTER TAHUN AJARAN
              buildDropdown(
                icon: Icons.calendar_month,
                value: selectedYear,
                items: [
                  '2025/2026',
                  '2026/2027',
                  '2027/2028',
                ],
                label: (value) => 'Tahun Ajaran $value',
                onChanged: (value) {
                  if (value == null) return;

                  setState(() {
                    selectedYear = value;
                  });

                  changePeriod();
                },
              ),

              const SizedBox(height: 12),

              // FILTER SEMESTER
              buildDropdown(
                icon: Icons.event_note,
                value: selectedSemester,
                items: [
                  'Semester 1',
                  'Semester 2',
                ],
                label: (value) => value,
                onChanged: (value) {
                  if (value == null) return;

                  setState(() {
                    selectedSemester = value;
                  });

                  changePeriod();
                },
              ),

              const SizedBox(height: 22),

              // JUDUL DAFTAR SISWA
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Daftar Siswa',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: warnaTeks,
                    ),
                  ),
                  Text(
                    '${students.length} Siswa',
                    style: const TextStyle(
                      color: primaryBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              if (isLoading)
                const Padding(
                  padding: EdgeInsets.all(35),
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (errorMessage != null)
                buildError()
              else if (students.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(30),
                  child: Column(
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 50,
                        color: warnaSekunder,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Belum ada data siswa',
                        style: TextStyle(color: warnaTeks),
                      ),
                    ],
                  ),
                )
              else
                ...students.map(buildStudentCard),

              const SizedBox(height: 15),

              // INFORMASI
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: primaryBlue.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: primaryBlue,
                      size: 25,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Pilih nama siswa untuk mengisi nilai dan deskripsi perkembangan rapor.',
                        style: TextStyle(
                          fontSize: 12,
                          color: primaryBlue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),

      // BOTTOM NAVBAR
      bottomNavigationBar: BottomNavBar(
        currentIndex: 3,
        onTap: navigateToPage,
      ),
    );
  }

  // DROPDOWN
  Widget buildDropdown({
    required IconData icon,
    required String value,
    required List<String> items,
    required String Function(String) label,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: warnaCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: warnaBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: warnaCard,
          icon: Icon(
            Icons.keyboard_arrow_down,
            color: warnaTeks,
          ),
          items: items.map((item) {
            return DropdownMenuItem(
              value: item,
              child: Row(
                children: [
                  Icon(
                    icon,
                    color: primaryBlue,
                    size: 21,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    label(item),
                    style: TextStyle(color: warnaTeks),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  // KARTU SISWA
  Widget buildStudentCard(Student student) {
    final sudahDiisi = reportStatus[student.id] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: warnaCard,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: warnaBorder),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 5,
        ),
        leading: CircleAvatar(
          radius: 23,
          backgroundColor: primaryBlue.withOpacity(0.12),
          child: Text(
            student.name.isNotEmpty
                ? student.name.substring(0, 1).toUpperCase()
                : '?',
            style: const TextStyle(
              color: primaryBlue,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        title: Text(
          student.name,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: warnaTeks,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            'NIS: ${student.nis} | Kelompok ${student.group}',
            style: TextStyle(
              fontSize: 11,
              color: warnaSekunder,
            ),
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              sudahDiisi
                  ? Icons.check_circle
                  : Icons.chevron_right,
              color: sudahDiisi ? Colors.green : primaryBlue,
              size: 25,
            ),
            if (sudahDiisi)
              const Text(
                'Terisi',
                style: TextStyle(
                  fontSize: 9,
                  color: Colors.green,
                ),
              ),
          ],
        ),
        onTap: () async {
          final result = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => PenilaianRaporScreen(
                student: student,
                year: selectedYear,
                semester: selectedSemester,
              ),
            ),
          );

          if (result == true && mounted) {
            await loadReportStatus();

            if (mounted) {
              setState(() {});
            }
          }
        },
      ),
    );
  }

  // PESAN ERROR
  Widget buildError() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: warnaCard,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 35,
          ),
          const SizedBox(height: 10),
          Text(
            'Gagal memuat data rapor',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: warnaTeks,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            errorMessage ?? '',
            style: TextStyle(
              color: warnaSekunder,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: loadStudents,
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}