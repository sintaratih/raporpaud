import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/login_screen.dart';
import 'services/notification_service.dart';
import 'theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://lxnzmrbdyiokienblhra.supabase.co',
    publishableKey: 'sb_publishable_syPrTniiEmV0cxJdZXt4vg_ztg7HEvy',
  );

  // Memuat tema yang tersimpan
  await ThemeController.loadTheme();

  // Inisialisasi layanan notifikasi
  await NotificationService.init();
  runApp(const RaporPAUD());
}

class RaporPAUD extends StatelessWidget {
  const RaporPAUD({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeController.isDark,
      builder: (context, isDark, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'RaporPAUD',

          themeMode: isDark
              ? ThemeMode.dark
              : ThemeMode.light,

          // TEMA TERANG
          theme: ThemeData(
            scaffoldBackgroundColor:const Color(0xFFF4F7FC),
            primaryColor: const Color(0xFF1765D9),
            textTheme: GoogleFonts.poppinsTextTheme(),
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1765D9),
              brightness: Brightness.light,
            ),
            useMaterial3: true,
          ),

          // TEMA GELAP
          darkTheme: ThemeData(
            scaffoldBackgroundColor:const Color(0xFF17243B),
            primaryColor: const Color(0xFF3989F5),
            textTheme: GoogleFonts.poppinsTextTheme(
              ThemeData.dark().textTheme,
            ),
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF3989F5),
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),

          home: const LoginScreen(),
        );
      },
    );
  }
}