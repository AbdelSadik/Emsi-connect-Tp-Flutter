import 'package:flutter/material.dart';
import '../widgets/effects.dart';

class CoursesPage extends StatelessWidget {
  const CoursesPage({super.key});

  static const Color primaryColor = Color(0xFF1B8A3C);

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> modules = [
      {
        'nom': 'Développement Multi-Plateforme',
        'enseignant': 'Mme Aouraghe',
        'heures': 32,
        'icone': Icons.menu_book,
      },
      {
        'nom': 'Bases de données avancées',
        'enseignant': 'M. Benali',
        'heures': 28,
        'icone': Icons.storage,
      },
      {
        'nom': 'Réseaux informatiques',
        'enseignant': 'M. Exemple',
        'heures': 24,
        'icone': Icons.network_check,
      },
      {
        'nom': 'Intelligence artificielle',
        'enseignant': 'Mme Idrissi',
        'heures': 30,
        'icone': Icons.psychology,
      },
      {
        'nom': 'Cybersécurité',
        'enseignant': 'M. Tazi',
        'heures': 26,
        'icone': Icons.security,
      },
      {
        'nom': 'Gestion de projet',
        'enseignant': 'Mme Alaoui',
        'heures': 20,
        'icone': Icons.computer,
      },
      {
        'nom': 'Architecture logicielle et conception orientée objet avancée',
        'enseignant': 'M. Chraibi',
        'heures': 36,
        'icone': Icons.computer,
      },
      {
        'nom': 'Anglais technique',
        'enseignant': 'Mme Smith',
        'heures': 18,
        'icone': Icons.menu_book,
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes cours'),
        centerTitle: true,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          HeroPanel(icon: Icons.school, title: 'Modules du semestre', subtitle: '${modules.length} modules'),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: modules.length,
              itemBuilder: (context, index) {
                final module = modules[index];
                final String nom = module['nom'] as String;
                final String enseignant = module['enseignant'] as String;
                final int heures = module['heures'] as int;
                final IconData icone = module['icone'] as IconData;

                const palette = [Color(0xFF1B8A3C), Color(0xFF2563C9), Color(0xFF7B45C4), Color(0xFFD9641E)];
                final color = palette[index % palette.length];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Entrance(
                    order: index < 5 ? index : 0,
                    child: Tilt3D(
                      onTap: () => ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(SnackBar(content: Text('Module sélectionné : $nom'))),
                      child: Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
                                child: Icon(icone, color: Colors.white),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(nom, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                    const SizedBox(height: 4),
                                    Text('$enseignant, $heures heures'),
                                  ],
                                ),
                              ),
                              Icon(Icons.chevron_right, color: color),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
