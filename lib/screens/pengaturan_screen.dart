import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme_controller.dart';
import '../widgets/bottom_navbar.dart';
import '../services/notification_service.dart';
import 'dashboard_screen.dart';
import 'data_siswa_screen.dart';
import 'absensi/absensi_screen.dart';
import 'rapor_screen.dart';
import 'login_screen.dart';

class PengaturanPage extends StatefulWidget {
  const PengaturanPage({super.key});

  @override
  State<PengaturanPage> createState() => _PengaturanPageState();
}

class _PengaturanPageState extends State<PengaturanPage> {
  final supabase = Supabase.instance.client;

  bool notifikasiAktif = true;
  bool get modeGelap => ThemeController.isDark.value;
  String bahasa = 'Indonesia';

  @override
  void initState() {
    super.initState();
    _muatPengaturanNotifikasi();
  }

  // MEMUAT STATUS NOTIFIKASI YANG TERSIMPAN
  Future<void> _muatPengaturanNotifikasi() async {
    final prefs = await SharedPreferences.getInstance();
    final aktif = prefs.getBool('notifikasi_aktif') ?? true;

    if (!mounted) return;

    setState(() {
      notifikasiAktif = aktif;
    });

    if (aktif) {
      await NotificationService.jadwalkanPengingatAbsensi();
    } else {
      await NotificationService.batalkanSemuaPengingat();
    }
  }

  // MENGUBAH STATUS NOTIFIKASI
  Future<void> _ubahNotifikasi(bool value) async {
    try {
      if (value) {
        await NotificationService.jadwalkanPengingatAbsensi();
      } else {
        await NotificationService.batalkanSemuaPengingat();
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('notifikasi_aktif', value);

      if (!mounted) return;

      setState(() {
        notifikasiAktif = value;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value
                ? 'Pengingat notifikasi diaktifkan'
                : 'Semua pengingat dinonaktifkan',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengatur notifikasi: $e'),
        ),
      );
    }
  }

  // WARNA
  Color get warnaLatar => Theme.of(context).scaffoldBackgroundColor;
  Color get warnaCard => Theme.of(context).colorScheme.surface;
  Color get warnaTeks => Theme.of(context).colorScheme.onSurface;

  // DATA PROFIL
  String get namaPengguna {
    final user = supabase.auth.currentUser;

    return user?.userMetadata?['full_name'] ??
        user?.userMetadata?['name'] ??
        'Operator PAUD';
  }

  String get emailPengguna {
    return supabase.auth.currentUser?.email ?? '-';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaLatar,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // PROFIL OPERATOR
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: warnaCard,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Color(0xFFDCEEFF),
                    child: Icon(
                      Icons.person,
                      size: 35,
                      color: Color(0xFF3989F5),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          namaPengguna,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: warnaTeks,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Operator PAUD',
                          style: TextStyle(
                            color: warnaTeks.withOpacity(0.75),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          emailPengguna,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: warnaTeks.withOpacity(0.65),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 5),
                  OutlinedButton.icon(
                    onPressed: ubahProfil,
                    icon: const Icon(Icons.edit, size: 15),
                    label: const Text(
                      'Ubah Profil',
                      style: TextStyle(fontSize: 11),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.blue,
                      side: const BorderSide(
                        color: Color(0xFFD4E5FF),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // PENGATURAN APLIKASI
            judulBagian(
              Icons.settings,
              'Pengaturan Aplikasi',
            ),

            Container(
              decoration: BoxDecoration(
                color: warnaCard,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  // NOTIFIKASI
                  SwitchListTile(
                    secondary: const CircleAvatar(
                      backgroundColor: Color(0xFFFFF1D5),
                      child: Icon(
                        Icons.notifications,
                        color: Colors.orange,
                      ),
                    ),
                    title: Text(
                      'Notifikasi',
                      style: TextStyle(
                        color: warnaTeks,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Atur notifikasi aplikasi',
                      style: TextStyle(
                        color: warnaTeks.withOpacity(0.65),
                        fontSize: 12,
                      ),
                    ),
                    value: notifikasiAktif,
                    activeThumbColor: Colors.blue,
                    onChanged: _ubahNotifikasi,
                  ),

                  const Divider(
                    indent: 18,
                    endIndent: 18,
                    height: 1,
                  ),

                  // MODE TAMPILAN
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFF0E5FF),
                      child: Icon(
                        Icons.dark_mode,
                        color: Colors.deepPurple,
                      ),
                    ),
                    title: Text(
                      'Mode Tampilan',
                      style: TextStyle(
                        color: warnaTeks,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Pilih tema aplikasi',
                      style: TextStyle(
                        color: warnaTeks.withOpacity(0.65),
                        fontSize: 12,
                      ),
                    ),
                    trailing: Switch(
                      value: modeGelap,
                      activeThumbColor: Colors.blue,
                      onChanged: (value) {
                        ThemeController.setDark(value);
                      },
                    ),
                  ),

                  const Divider(
                    indent: 18,
                    endIndent: 18,
                    height: 1,
                  ),

                  // BAHASA
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFDDF8ED),
                      child: Icon(
                        Icons.language,
                        color: Colors.green,
                      ),
                    ),
                    title: Text(
                      'Bahasa',
                      style: TextStyle(
                        color: warnaTeks,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Pilih bahasa aplikasi',
                      style: TextStyle(
                        color: warnaTeks.withOpacity(0.65),
                        fontSize: 12,
                      ),
                    ),
                    trailing: DropdownButton<String>(
                      value: bahasa,
                      underline: const SizedBox(),
                      dropdownColor: warnaCard,
                      style: TextStyle(
                        color: warnaTeks,
                        fontSize: 13,
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Indonesia',
                          child: Text('Indonesia'),
                        ),
                        DropdownMenuItem(
                          value: 'English',
                          child: Text('English'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            bahasa = value;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // TENTANG APLIKASI
            judulBagian(
              Icons.info,
              'Tentang Aplikasi',
            ),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: warnaCard,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.info_outline,
                      color: Colors.blue,
                    ),
                    title: Text(
                      'Tentang Aplikasi',
                      style: TextStyle(color: warnaTeks),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      color: warnaTeks,
                    ),
                    onTap: () {
                      tampilkanInfo(
                        'Tentang PAUD Smart Report',
                        'PAUD Smart Report adalah aplikasi rapor dan absensi PAUD '
                        'untuk memudahkan pengelolaan sekolah.',
                      );
                    },
                  ),

                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.description_outlined,
                      color: Colors.blue,
                    ),
                    title: Text(
                      'Kebijakan Privasi',
                      style: TextStyle(color: warnaTeks),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      color: warnaTeks,
                    ),
                    onTap: () {
                      tampilkanInfo(
                        'Kebijakan Privasi',
                        'Informasi mengenai penggunaan dan '
                        'perlindungan data pengguna aplikasi.',
                      );
                    },
                  ),

                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.headset_mic_outlined,
                      color: Colors.blue,
                    ),
                    title: Text(
                      'Pusat Bantuan',
                      style: TextStyle(color: warnaTeks),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      color: warnaTeks,
                    ),
                    onTap: () {
                      tampilkanInfo(
                        'Pusat Bantuan',
                        'Hubungi pengelola aplikasi apabila '
                        'mengalami kendala penggunaan.',
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // TOMBOL KELUAR
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFE8EB),
                  foregroundColor: Colors.redAccent,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                icon: const Icon(Icons.logout),
                label: const Text(
                  'Keluar',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed: konfirmasiKeluar,
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),

      // BOTTOM NAVIGATION
      bottomNavigationBar: BottomNavBar(
        currentIndex: 4,
        onTap: (index) {
          if (index == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const DashboardScreen(),
              ),
            );
          } else if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const DataSiswaScreen(),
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
            // Tetap di halaman pengaturan
          }
        },
      ),
    );
  }

  // JUDUL BAGIAN
  Widget judulBagian(
    IconData icon,
    String judul,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(
            icon,
            color: Colors.blue,
            size: 27,
          ),
          const SizedBox(width: 10),
          Text(
            judul,
            style: TextStyle(
              color: warnaTeks,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // UBAH PROFIL
  Future<void> ubahProfil() async {
    final controller = TextEditingController(text: namaPengguna);

    final namaBaru = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Ubah Profil'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Nama Operator',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  controller.text.trim(),
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (namaBaru == null || namaBaru.isEmpty) return;

    try {
      await supabase.auth.updateUser(
        UserAttributes(
          data: {
            'full_name': namaBaru,
          },
        ),
      );

      if (!mounted) return;

      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil berhasil diperbarui'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengubah profil: $e'),
        ),
      );
    }
  }

  // INFORMASI APLIKASI
  void tampilkanInfo(
    String judul,
    String isi,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(judul),
          content: Text(isi),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  // KONFIRMASI KELUAR
  void konfirmasiKeluar() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Keluar Aplikasi?'),
          content: const Text(
            'Apakah kamu yakin ingin keluar dari akun?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(dialogContext);

                try {
                  await supabase.auth.signOut();

                  if (!mounted) return;

                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(),
                    ),
                    (route) => false,
                  );
                } catch (e) {
                  if (!mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal keluar: $e'),
                    ),
                  );
                }
              },
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );
  }
}