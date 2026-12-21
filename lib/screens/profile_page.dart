import 'package:flutter/material.dart';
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
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Bandeau : Stack dans un SizedBox de hauteur définie
              SizedBox(
                height: 150,
                child: Stack(
                  children: [
                    Container(
                      height: 110,
                      decoration: BoxDecoration(
                        color: Colors.blue.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    const Align(
                      alignment: Alignment.bottomCenter,
                      child: CircleAvatar(
                        radius: 45,
                        child: Icon(Icons.person, size: 48),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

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
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Text('$label : $value', style: const TextStyle(fontSize: 16)),
    );
  }
}
