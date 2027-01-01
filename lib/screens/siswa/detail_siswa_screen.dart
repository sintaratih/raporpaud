import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'form_siswa_screen.dart';

class DetailSiswaScreen extends StatelessWidget {
  final Map<String, String> siswa;

  const DetailSiswaScreen({
    super.key,
    required this.siswa,
  });

  static const Color primaryBlue = Color(0xFF1765D9);

  Future<void> _hapusSiswa(BuildContext context) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Data Siswa?'),
        content: Text(
          'Apakah kamu yakin ingin menghapus data ${siswa['nama']}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi != true || !context.mounted) return;

    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;

      if (user == null) {
        throw Exception('Pengguna belum login.');
      }

      final operatorData = await supabase
          .from('operator_sekolah')
          .select('sekolah_id')
          .eq('user_id', user.id)
          .maybeSingle();

      if (operatorData == null || operatorData['sekolah_id'] == null) {
        throw Exception('Data sekolah operator tidak ditemukan.');
      }

      final siswaId = siswa['id'];

      if (siswaId == null || siswaId.isEmpty) {
        throw Exception('ID siswa tidak ditemukan.');
      }

      await supabase
          .from('siswa')
          .delete()
          .eq('id', siswaId)
          .eq('sekolah_id', operatorData['sekolah_id']);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data siswa berhasil dihapus.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, {'_aksi': 'hapus'});
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus data siswa: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Detail Siswa',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
          ),
        ),
        backgroundColor: theme.appBarTheme.backgroundColor ??
            theme.scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(
          color: theme.iconTheme.color,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // KARTU PROFIL SISWA
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 42,
                    backgroundColor: colors.primaryContainer,
                    child: Text(
                      _inisial(siswa['nama'] ?? ''),
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: colors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    siswa['nama'] ?? '-',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    siswa['kelompok'] ?? '-',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // KARTU IDENTITAS SISWA
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Identitas Siswa',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 18),

                  _detailItem(context, 'Nama Lengkap', siswa['nama']),
                  _detailItem(context, 'NIK', siswa['nik']),
                  _detailItem(context, 'NIS', siswa['nis']),
                  _detailItem(context, 'NISN', siswa['nisn']),
                  _detailItem(context, 'Kelompok', siswa['kelompok']),
                  _detailItem(context, 'Tahun Masuk', siswa['tahun_masuk']),
                  _detailItem(
                    context,
                    'Tanggal Lahir',
                    siswa['tanggal_lahir'],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // TOMBOL EDIT
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final hasil = await Navigator.push<Map<String, String>>(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FormSiswaScreen(
                        initialData: siswa,
                      ),
                    ),
                  );

                  if (hasil != null && context.mounted) {
                    Navigator.pop(context, hasil);
                  }
                },
                icon: const Icon(Icons.edit),
                label: const Text('Edit Data Siswa'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // TOMBOL HAPUS
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () => _hapusSiswa(context),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Hapus Data Siswa'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // WIDGET DETAIL IDENTITAS
  Widget _detailItem(
    BuildContext context,
    String label,
    String? value,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value?.isNotEmpty == true ? value! : '-',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            color: colors.outlineVariant,
          ),
        ],
      ),
    );
  }

  // MENGAMBIL INISIAL NAMA SISWA
  String _inisial(String nama) {
    final bagianNama = nama.trim().split(' ');

    if (bagianNama.isEmpty || nama.trim().isEmpty) {
      return '?';
    }

    if (bagianNama.length == 1) {
      return bagianNama.first[0].toUpperCase();
    }

    return '${bagianNama[0][0]}${bagianNama[1][0]}'.toUpperCase();
  }
}