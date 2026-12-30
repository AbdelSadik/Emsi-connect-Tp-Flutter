import 'package:flutter/material.dart';
import '../widgets/effects.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Page « Mes tâches » : CRUD complet sur la table PostgreSQL `tasks`
/// avec mise à jour en temps réel (Supabase Realtime).
class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  final supabase = Supabase.instance.client;

  // La page n'est accessible qu'après authentification.
  late final String _uid = supabase.auth.currentUser!.id;

  late Stream<List<Map<String, dynamic>>> _tasksStream = _createStream();

  /// Flux temps réel des tâches de l'utilisateur, plus récentes en premier.
  Stream<List<Map<String, dynamic>>> _createStream() {
    return supabase
        .from('tasks')
        .stream(primaryKey: ['id'])
        .eq('user_id', _uid)
        .order('created_at', ascending: false);
  }

  /// Relance le flux : garantit une liste à jour après chaque modification
  /// (notamment après une suppression, que Realtime ne diffuse pas toujours
  /// pour un flux filtré).
  void _refresh() {
    if (!mounted) return;
    setState(() => _tasksStream = _createStream());
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ------------------------------------------------------------------
  // A. CREATE : ajouter une tâche
  // ------------------------------------------------------------------
  Future<void> _addTask() async {
    final result = await showDialog<_TaskFormResult>(
      context: context,
      builder: (_) => const _TaskFormDialog(),
    );
    if (result == null) return;

    try {
      await supabase.from('tasks').insert({
        'title': result.title,
        'description': result.description,
        'completed': false,
        'user_id': _uid,
      });
      if (!mounted) return;
      _showMessage('Tâche ajoutée');
      _refresh();
    } on PostgrestException catch (e) {
      if (!mounted) return;
      _showMessage("Erreur lors de l'ajout : ${e.message}");
    } catch (_) {
      if (!mounted) return;
      _showMessage('Une erreur est survenue.');
    }
  }

  // ------------------------------------------------------------------
  // C. UPDATE : modifier le titre et la description
  // ------------------------------------------------------------------
  Future<void> _editTask(Map<String, dynamic> task) async {
    final result = await showDialog<_TaskFormResult>(
      context: context,
      builder: (_) => _TaskFormDialog(
        initialTitle: (task['title'] as String?) ?? '',
        initialDescription: (task['description'] as String?) ?? '',
        isEditing: true,
      ),
    );
    if (result == null) return;

    try {
      await supabase.from('tasks').update({
        'title': result.title,
        'description': result.description,
      }).eq('id', task['id']);
      if (!mounted) return;
      _showMessage('Tâche modifiée');
      _refresh();
    } on PostgrestException catch (e) {
      if (!mounted) return;
      _showMessage('Erreur lors de la modification : ${e.message}');
    } catch (_) {
      if (!mounted) return;
      _showMessage('Une erreur est survenue.');
    }
  }

  // ------------------------------------------------------------------
  // C. UPDATE : changer l'état (terminée / non terminée)
  // ------------------------------------------------------------------
  Future<void> _toggleCompleted(dynamic taskId, bool completed) async {
    try {
      await supabase
          .from('tasks')
          .update({'completed': completed}).eq('id', taskId);
      _refresh();
    } on PostgrestException catch (e) {
      if (!mounted) return;
      _showMessage('Erreur de mise à jour : ${e.message}');
    } catch (_) {
      if (!mounted) return;
      _showMessage('Une erreur est survenue.');
    }
  }

  // ------------------------------------------------------------------
  // D. DELETE : supprimer avec confirmation
  // ------------------------------------------------------------------
  Future<void> _deleteTask(dynamic taskId, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la tâche ?'),
        content: Text('« $title » sera supprimée définitivement.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await supabase.from('tasks').delete().eq('id', taskId);
      if (!mounted) return;
      _showMessage('Tâche supprimée');
      _refresh();
    } on PostgrestException catch (e) {
      if (!mounted) return;
      _showMessage('Erreur lors de la suppression : ${e.message}');
    } catch (_) {
      if (!mounted) return;
      _showMessage('Une erreur est survenue.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes tâches'),
        centerTitle: true,
        foregroundColor: Colors.white,
      ),

      // ----------------------------------------------------------------
      // B. READ : flux temps réel des tâches de l'utilisateur connecté
      // ----------------------------------------------------------------
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _tasksStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Erreur de chargement des tâches.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final tasks = snapshot.data!;
          if (tasks.isEmpty) {
            return const Center(
              child: Text('Aucune tâche. Appuyez sur + pour en ajouter.'),
            );
          }

          final done = tasks.where((t) => t['completed'] == true).length;

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(0, 0, 0, 90),
            itemCount: tasks.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return HeroPanel(
                  icon: Icons.task_alt,
                  title: '$done sur ${tasks.length} terminées',
                  subtitle: 'Votre progression',
                );
              }
              final task = tasks[index - 1];
              final title = (task['title'] as String?) ?? 'Sans titre';
              final description = (task['description'] as String?) ?? '';
              final completed = (task['completed'] as bool?) ?? false;

              return Card(
                margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                child: ListTile(
                  leading: Checkbox(
                    value: completed,
                    onChanged: (value) =>
                        _toggleCompleted(task['id'], value ?? false),
                  ),
                  title: Text(
                    title,
                    style: TextStyle(
                      decoration:
                          completed ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  subtitle: description.isEmpty ? null : Text(description),
                  onTap: () => _editTask(task),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Modifier',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _editTask(task),
                      ),
                      IconButton(
                        tooltip: 'Supprimer',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _deleteTask(task['id'], title),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),

      floatingActionButton: FloatingActionButton(
        foregroundColor: Colors.white,
        tooltip: 'Ajouter une tâche',
        onPressed: _addTask,
        child: const Icon(Icons.add),
      ),
    );
  }
}

/// Valeurs saisies dans le formulaire.
class _TaskFormResult {
  const _TaskFormResult(this.title, this.description);

  final String title;
  final String description;
}

/// Boîte de dialogue avec formulaire (titre + description),
/// utilisée pour l'ajout et la modification.
class _TaskFormDialog extends StatefulWidget {
  const _TaskFormDialog({
    this.initialTitle = '',
    this.initialDescription = '',
    this.isEditing = false,
  });

  final String initialTitle;
  final String initialDescription;
  final bool isEditing;

  @override
  State<_TaskFormDialog> createState() => _TaskFormDialogState();
}

class _TaskFormDialogState extends State<_TaskFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _descriptionController =
        TextEditingController(text: widget.initialDescription);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      _TaskFormResult(
        _titleController.text.trim(),
        _descriptionController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEditing ? 'Modifier la tâche' : 'Nouvelle tâche'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Titre',
                  prefixIcon: Icon(Icons.title),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Le titre est obligatoire';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(widget.isEditing ? 'Enregistrer' : 'Ajouter'),
        ),
      ],
    );
  }
}
