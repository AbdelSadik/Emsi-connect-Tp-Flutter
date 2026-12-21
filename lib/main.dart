// Importe Material (MaterialApp, widgets de base).
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'screens/home_page.dart';
import 'screens/login_page.dart';
import 'theme/app_theme.dart';

// Point d'entrée de l'application : Flutter commence ici.
Future<void> main() async {
  await Supabase.initialize(
   url: 'https://zjizldojwsdqpjwtghkf.supabase.co',
    publishableKey: 'sb_publishable_7KKUhPmxawarBHIPk9huOQ_U_ZIwHya',
  );
  runApp(
 const ProviderScope(
 child: MyApp(),
 ),
);
}

// Widget racine de l'application.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Une SEULE MaterialApp pour toute l'application : le thème est déclaré
    // ici, les pages ne créent jamais leur propre MaterialApp.
    // ValueListenableBuilder reconstruit l'app quand le mode clair/sombre change.
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'EMSI Connect',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,

          // Gestion automatique de la session : à chaque connexion ou
          // déconnexion, le flux émet un événement et l'écran change seul.
          home: StreamBuilder<AuthState>(
            stream: Supabase.instance.client.auth.onAuthStateChange,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Scaffold(
                  body: Center(child: Text('Erreur d’authentification')),
                );
              }

              final session = Supabase.instance.client.auth.currentSession;

              if (session != null) {
                return const HomePage();
              }
              return const LoginPage();
            },
          ),
        );
      },
    );
  }
}
