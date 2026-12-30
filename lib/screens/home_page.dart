import 'dart:async';
import 'package:flutter/material.dart';
import '../features/average_page.dart';
import '../features/dashboard_panel.dart';
import '../features/presence_page.dart';
import '../features/quiz_page.dart';
import '../features/reminders_page.dart';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'about_page.dart';
import 'conversations_page.dart';
import 'courses_page.dart';
import 'location_page.dart';
import 'multimedia_page.dart';
import 'planning_page.dart';
import 'profile_page.dart';
import 'settings_page.dart';
import 'tasks_page.dart';
import '../theme/app_theme.dart';
import '../widgets/effects.dart';
import '../widgets/theme_toggle_button.dart';

void _open(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));

/// Structure principale : 4 onglets et un bouton central pour l'assistant IA.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;
  final Set<int> _visited = {0}; // un onglet n'est chargé qu'à sa 1re visite

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => checkReminders(context));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _go(int i) => setState(() {
        _index = i;
        _visited.add(i);
      });

  Widget _item(int i, IconData icon, String label) {
    final colors = Theme.of(context).colorScheme;
    final active = _index == i;
    final color = active ? colors.primary : colors.onSurfaceVariant;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _go(i),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: active ? 1.25 : 1,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutBack,
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 11, color: color)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const _Dashboard(),
      const CoursesPage(),
      const TasksPage(),
      const ProfilePage(),
    ];
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < pages.length; i++)
            _visited.contains(i) ? pages[i] : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 6, 14, 10),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(32),
            boxShadow: const [
              BoxShadow(color: Color(0x3307402A), blurRadius: 24, offset: Offset(0, 10)),
            ],
          ),
          child: Row(
            children: [
              _item(0, Icons.home_rounded, 'Accueil'),
              _item(1, Icons.menu_book_rounded, 'Cours'),
              Tilt3D(
                onTap: () => _open(context, const ConversationsPage()),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppTheme.gradient,
                    boxShadow: [
                      BoxShadow(color: Color(0x8835D08A), blurRadius: 16),
                    ],
                  ),
                  child: const Icon(Icons.auto_awesome, color: Colors.white),
                ),
              ),
              _item(2, Icons.task_alt_rounded, 'Tâches'),
              _item(3, Icons.person_rounded, 'Profil'),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard();

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final name = (user?.userMetadata?['full_name'] as String?)?.trim() ?? '';
    final first = name.isEmpty ? 'Étudiant' : name.split(' ').first;

    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(22, MediaQuery.paddingOf(context).top + 14, 14, 26),
            decoration: const BoxDecoration(
              gradient: AppTheme.gradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconTheme(
                  data: const IconThemeData(color: Colors.white),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset('assets/images/emsi.jpg', width: 40, height: 40),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text('EMSI Connect',
                            style: TextStyle(color: Colors.white70, fontSize: 16)),
                      ),
                      const ThemeToggleButton(),
                      PopupMenuButton<int>(
                        tooltip: 'Menu',
                        icon: const Icon(Icons.grid_view_rounded, color: Colors.white),
                        position: PopupMenuPosition.under,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        onSelected: (v) async {
                          if (v == 0) _open(context, const SettingsPage());
                          if (v == 1) _open(context, const AboutPage());
                          if (v == 2) await Supabase.instance.client.auth.signOut();
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 0, child: ListTile(leading: Icon(Icons.settings_outlined), title: Text('Paramètres'))),
                          PopupMenuItem(value: 1, child: ListTile(leading: Icon(Icons.info_outline), title: Text('À propos'))),
                          PopupMenuItem(value: 2, child: ListTile(leading: Icon(Icons.logout), title: Text('Déconnexion'))),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Image.asset(
                  'assets/images/honoris.png',
                  height: 34,
                  errorBuilder: (_, _, _) => const Text('Honoris United Universities',
                      style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 14),
                Text('Bonjour, $first',
                    style: const TextStyle(
                        color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
                const Text('Étudiez, planifiez, avancez.',
                    style: TextStyle(color: Colors.white70, fontSize: 15)),
              ],
            ),
          ),
          // La carte image chevauche l'en-tête
          Transform.translate(
            offset: Offset.zero,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Column(
                    children: [
                      const Cube3D(),
                      const DashboardPanel(),
                      const SizedBox(height: 12),
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, box) => GridView.count(
                          padding: EdgeInsets.zero,
                          crossAxisCount: box.maxWidth < 600 ? 2 : 3,
                          childAspectRatio: 1.15,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          children: const [
                            _Shortcut(5, Icons.alarm, 'Rappels', 'Cours et échéances', Color(0xFFC2364F), RemindersPage()),
                            _Shortcut(6, Icons.quiz, 'Quiz IA', 'Réviser', Color(0xFF4B53C4), QuizPage()),
                            _Shortcut(7, Icons.calculate, 'Moyenne', 'Mes notes', Color(0xFF1B8A3C), AveragePage()),
                            _Shortcut(8, Icons.qr_code_2, 'Présence', 'Scan QR', Color(0xFF455A64), PresencePage()),
                            _Shortcut(1, Icons.calendar_month, 'Planning', 'Mes séances', Color(0xFF2563C9), PlanningPage()),
                            _Shortcut(2, Icons.perm_media, 'Multimédia', 'Photos et audio', Color(0xFF7B45C4), MultimediaPage()),
                            _Shortcut(3, Icons.auto_awesome, 'Assistant IA', 'Posez une question', Color(0xFF0E8C91), ConversationsPage()),
                            _Shortcut(4, Icons.location_on, 'Campus', 'Me localiser', Color(0xFFD9641E), LocationPage()),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(this.order, this.icon, this.title, this.subtitle, this.color, this.page);

  final int order;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Widget page;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Entrance(
      order: order,
      child: Tilt3D(
        onTap: () => _open(context, page),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: .25), blurRadius: 18, offset: const Offset(0, 10)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CircleAvatar(backgroundColor: color, child: Icon(icon, color: Colors.white)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
