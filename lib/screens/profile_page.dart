import 'package:flutter/material.dart';
import '../widgets/effects.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'student_details_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    // Utilisateur actuellement connecté (null si aucune session)
    final user = Supabase.instance.client.auth.currentUser;

    final fullName = (user?.userMetadata?['full_name'] as String?)?.trim();
    final displayName =
        (fullName != null && fullName.isNotEmpty) ? fullName : 'Non renseigné';
    final email = user?.email ?? 'Non renseigné';
    final id = user?.id ?? 'Non disponible';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon profil'),
        centerTitle: true,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HeroPanel(icon: Icons.person, title: displayName, subtitle: 'Informatique, S5'),
              const SizedBox(height: 8),

              // Nom, Email et ID viennent de Supabase Auth
              _InfoTile(label: 'Nom', value: displayName),
              const SizedBox(height: 12),
              const _InfoTile(label: 'Filière', value: 'Informatique'),
              const SizedBox(height: 12),
              const _InfoTile(label: 'Niveau', value: 'S5'),
              const SizedBox(height: 12),
              _InfoTile(label: 'Email', value: email),
              const SizedBox(height: 12),
              _InfoTile(label: 'ID', value: id),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => StudentDetailsPage(
                        studentName: displayName,
                        program: 'Informatique',
                      ),
                    ),
                  );
                },
                child: const Text('Voir les détails'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une information présentée dans un Container avec Padding.
class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        title: Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(label),
      ),
    );
  }
}
