import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../widgets/bottom_navbar.dart';
import 'data_siswa_screen.dart';
import 'absensi/absensi_screen.dart';
import 'rapor_screen.dart';
import 'pengaturan_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final supabase = Supabase.instance.client;

  int jumlahSiswa = 0;
  int raporSelesai = 0;
  int belumSelesai = 0;
  int kehadiranHariIni = 0;

  String namaSekolah = 'PAUD';
  String tahunAjaran = '2026/2027';
  String semester = 'Semester 1';

  bool sedangMemuat = true;
  bool gagalMemuat = false;

  @override
  void initState() {
    super.initState();
    ambilDataDashboard();
  }

  Future<void> ambilDataDashboard() async {
    if (mounted) {
      setState(() {
        sedangMemuat = true;
        gagalMemuat = false;
      });
    }

    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        throw Exception('Pengguna belum login.');
      }

      // Mengambil sekolah operator yang sedang login.
      final operatorData = await supabase
          .from('operator_sekolah')
          .select('sekolah_id')
          .eq('user_id', user.id)
          .maybeSingle();

      if (operatorData == null || operatorData['sekolah_id'] == null) {
        throw Exception('Data sekolah operator tidak ditemukan.');
      }

      final sekolahId = operatorData['sekolah_id'];

      // Mengambil nama sekolah.
      final sekolahData = await supabase
          .from('sekolah')
          .select('nama_sekolah')
          .eq('id', sekolahId)
          .maybeSingle();

      final nama = sekolahData?['nama_sekolah'] is String
        ? sekolahData!['nama_sekolah'] as String
        : 'PAUD';

      // Mengambil seluruh siswa milik sekolah.
      final siswaData = await supabase
          .from('siswa')
          .select('id')
          .eq('sekolah_id', sekolahId);

      final daftarIdSiswa = <String>[];

      for (final siswa in siswaData) {
        final id = siswa['id'];
        if (id is String) {
          daftarIdSiswa.add(id);
        }
      }

      final totalSiswa = daftarIdSiswa.length;

      // Menghitung siswa yang sudah memiliki penilaian rapor.
      final siswaSudahMengisi = <String>{};

      if (daftarIdSiswa.isNotEmpty) {
        final raporData = await supabase
            .from('penilaian_rapor')
            .select('siswa_id')
            .eq('tahun_ajaran', tahunAjaran)
            .eq('semester', semester)
            .inFilter('siswa_id', daftarIdSiswa);

        for (final rapor in raporData) {
          final siswaId = rapor['siswa_id'];

          if (siswaId is String) {
            siswaSudahMengisi.add(siswaId);
          }
        }
      }

      // Menghitung kehadiran hari ini.
      int totalHadir = 0;

      final sekarang = DateTime.now();
      final tanggalHariIni =
          '${sekarang.year}-${sekarang.month.toString().padLeft(2, '0')}-${sekarang.day.toString().padLeft(2, '0')}';

      if (daftarIdSiswa.isNotEmpty) {
        final absensiData = await supabase
            .from('absensi')
            .select('status, siswa!inner(sekolah_id)')
            .eq('tanggal', tanggalHariIni)
            .eq('siswa.sekolah_id', sekolahId);

        for (final absensi in absensiData) {
          if (absensi['status'] == 'Hadir') {
            totalHadir++;
          }
        }
      }

      if (!mounted) return;

      setState(() {
        namaSekolah = nama;
        jumlahSiswa = totalSiswa;
        raporSelesai = siswaSudahMengisi.length;
        belumSelesai = totalSiswa - siswaSudahMengisi.length;
        kehadiranHariIni = totalHadir;
        sedangMemuat = false;
        gagalMemuat = false;
      });
    } catch (e) {
      debugPrint('Gagal mengambil data dashboard: $e');

      if (!mounted) return;

      setState(() {
        sedangMemuat = false;
        gagalMemuat = true;
      });
    }
  }

  Future<void> bukaDataSiswa() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const DataSiswaScreen(),
      ),
    );

    if (mounted) {
      ambilDataDashboard();
    }
  }

  void bukaAbsensi() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AbsensiScreen(),
      ),
    ).then((_) {
      if (mounted) ambilDataDashboard();
    });
  }

  void bukaRapor() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const RaporScreen(),
      ),
    ).then((_) {
      if (mounted) ambilDataDashboard();
    });
  }

  void bukaPengaturan() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const PengaturanPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final warnaTeks = theme.colorScheme.onSurface;
    final warnaSekunder = theme.colorScheme.onSurfaceVariant;

    final double progress = jumlahSiswa == 0
        ? 0
        : raporSelesai / jumlahSiswa;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: ambilDataDashboard,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 24,
                      backgroundColor: Color(0xFF1765D9),
                      child: Icon(
                        Icons.school_rounded,
                        color: Colors.white,
                        size: 25,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Halo, Operator',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: warnaTeks,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            namaSekolah,
                            style: TextStyle(
                              fontSize: 12,
                              color: warnaSekunder,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // TAHUN AJARAN
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1765D9),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_month_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tahun Ajaran',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tahunAjaran,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            semester,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // RINGKASAN
                Text(
                  'Ringkasan Data',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: warnaTeks,
                  ),
                ),

                const SizedBox(height: 13),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 11,
                  mainAxisSpacing: 11,
                  childAspectRatio: 1.65,
                  children: [
                    StatCard(
                      title: 'Total Siswa',
                      value: sedangMemuat
                          ? '...'
                          : gagalMemuat
                              ? '-'
                              : jumlahSiswa.toString(),
                      icon: Icons.people_outline,
                      color: const Color(0xFF1765D9),
                    ),
                    StatCard(
                      title: 'Rapor Terisi',
                      value: sedangMemuat
                          ? '...'
                          : gagalMemuat
                              ? '-'
                              : raporSelesai.toString(),
                      icon: Icons.assignment_turned_in_outlined,
                      color: const Color(0xFF16A879),
                    ),
                    StatCard(
                      title: 'Belum Terisi',
                      value: sedangMemuat
                          ? '...'
                          : gagalMemuat
                              ? '-'
                              : belumSelesai.toString(),
                      icon: Icons.access_time_rounded,
                      color: const Color(0xFFFF9D35),
                    ),
                    StatCard(
                      title: 'Kehadiran Hari Ini',
                      value: sedangMemuat
                          ? '...'
                          : gagalMemuat
                              ? '-'
                              : kehadiranHariIni.toString(),
                      icon: Icons.event_available_outlined,
                      color: const Color(0xFF7650D9),
                    ),
                  ],
                ),

                if (gagalMemuat) ...[
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton.icon(
                      onPressed: ambilDataDashboard,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Muat ulang data'),
                    ),
                  ),
                ],

                const SizedBox(height: 25),

                // MENU UTAMA
                Text(
                  'Menu Utama',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: warnaTeks,
                  ),
                ),

                const SizedBox(height: 13),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 2.3,
                  children: [
                    MenuCard(
                      title: 'Data Siswa',
                      icon: Icons.people_outline,
                      color: const Color(0xFF1765D9),
                      onTap: bukaDataSiswa,
                    ),
                    MenuCard(
                      title: 'Absensi',
                      icon: Icons.calendar_month_outlined,
                      color: const Color(0xFF16A879),
                      onTap: bukaAbsensi,
                    ),
                    MenuCard(
                      title: 'Rapor',
                      icon: Icons.menu_book_outlined,
                      color: const Color(0xFF7650D9),
                      onTap: bukaRapor,
                    ),
                    MenuCard(
                      title: 'Pengaturan',
                      icon: Icons.settings_outlined,
                      color: const Color(0xFFFF9235),
                      onTap: bukaPengaturan,
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                // PROGRESS RAPOR
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.bar_chart_rounded,
                            color: const Color(0xFF1765D9),
                            size: 22,
                          ),
                          const SizedBox(width: 9),
                          Text(
                            'Progress Pengisian Rapor',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: warnaTeks,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 17),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Penyelesaian rapor',
                            style: TextStyle(
                              fontSize: 11,
                              color: warnaSekunder,
                            ),
                          ),
                          Text(
                            sedangMemuat
                                ? '...'
                                : gagalMemuat
                                    ? '-'
                                    : '${(progress * 100).round()}%',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: warnaTeks,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 9),

                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: LinearProgressIndicator(
                          value: sedangMemuat || gagalMemuat
                              ? 0
                              : progress,
                          minHeight: 9,
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(
                            Color(0xFF16A879),
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        sedangMemuat
                            ? 'Memuat data rapor...'
                            : gagalMemuat
                                ? 'Data rapor belum dapat dimuat.'
                                : '$raporSelesai dari $jumlahSiswa siswa sudah memiliki penilaian rapor.',
                        style: TextStyle(
                          fontSize: 11,
                          color: warnaSekunder,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),

      // NAVIGASI BAWAH
      bottomNavigationBar: BottomNavBar(
        currentIndex: 0,
        onTap: (index) {
          if (index == 1) {
            bukaDataSiswa();
          } else if (index == 2) {
            bukaAbsensi();
          } else if (index == 3) {
            bukaRapor();
          } else if (index == 4) {
            bukaPengaturan();
          }
        },
      ),
    );
  }
}

// KARTU STATISTIK
class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              color: color,
              size: 21,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 10,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 19,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// KARTU MENU
class MenuCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const MenuCard({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: theme.colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: color,
                size: 25,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}