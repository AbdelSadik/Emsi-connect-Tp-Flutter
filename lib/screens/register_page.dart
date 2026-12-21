import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../utils/validators.dart';
import '../widgets/theme_toggle_button.dart';

/// Écran d'inscription : 4 champs + 2 champs bonus facultatifs.
/// Crée un vrai compte via Supabase Auth (email / mot de passe).
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _phoneController = TextEditingController(); // bonus
  final _descriptionController = TextEditingController(); // bonus

  bool _showPassword = false;
  bool _showConfirm = false;
  bool _isLoading = false;
  AutovalidateMode _autoMode = AutovalidateMode.disabled;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _phoneController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (_isLoading) return; // empêche un 2e appel simultané

    // Validation locale avant tout appel à Supabase
    if (!_formKey.currentState!.validate()) {
      setState(() => _autoMode = AutovalidateMode.onUserInteraction);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final supabase = Supabase.instance.client;
      final response = await supabase.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        data: {
          'full_name': _nameController.text.trim(),
        },
      );

      if (!mounted) return;

      // Quand la confirmation par email est activée, Supabase ne renvoie
      // pas d'erreur pour un email déjà inscrit : il renvoie un utilisateur
      // dont la liste d'identités est vide.
      final identities = response.user?.identities;
      if (identities != null && identities.isEmpty) {
        _showMessage('Cette adresse email est déjà utilisée.');
        return;
      }

      if (response.session == null) {
        // Confirmation par email activée : pas de session immédiate.
        _showMessage(
          'Compte créé. Vérifiez votre boîte mail pour confirmer '
          'votre adresse, puis connectez-vous.',
        );
      } else {
        _showMessage('Compte créé avec succès');
      }

      // Ferme RegisterPage (ouverte avec Navigator.push depuis LoginPage)
      // pour revenir à la route racine, qui observe la session.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthException catch (e) {
      if (!mounted) return;
      _showMessage(_authErrorMessage(e));
    } catch (e) {
      if (!mounted) return;
      _showMessage(
        _isNetworkError(e)
            ? 'Problème de connexion réseau. Vérifiez votre internet.'
            : 'Une erreur est survenue. Réessayez.',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  bool _isNetworkError(Object e) {
    final text = e.toString().toLowerCase();
    return text.contains('socket') ||
        text.contains('host lookup') ||
        text.contains('clientexception') ||
        text.contains('retryable') ||
        text.contains('network') ||
        text.contains('connection');
  }

  /// Traduit les erreurs Supabase Auth en messages lisibles.
  String _authErrorMessage(AuthException e) {
    final code = e.code ?? '';
    final message = e.message.toLowerCase();

    if (_isNetworkError(e)) {
      return 'Problème de connexion réseau. Vérifiez votre internet.';
    }
    if (code == 'user_already_exists' ||
        code == 'email_exists' ||
        message.contains('already registered')) {
      return 'Cette adresse email est déjà utilisée.';
    }
    if (code == 'weak_password' || message.contains('password')) {
      return 'Mot de passe trop faible ou invalide.';
    }
    if (code == 'email_address_invalid' ||
        code == 'validation_failed' ||
        message.contains('invalid email')) {
      return 'Adresse email invalide.';
    }
    if (code == 'signup_disabled') {
      return "Les inscriptions sont désactivées dans Supabase.";
    }
    if (code == 'over_email_send_rate_limit' ||
        code == 'over_request_rate_limit' ||
        e.statusCode == '429') {
      return 'Trop de demandes. Réessayez dans quelques minutes.';
    }
    return "Échec de l'inscription. ${e.message}";
  }

  /// Bouton œil réutilisé par les deux champs de mot de passe.
  Widget _eyeButton({required bool visible, required VoidCallback onPressed}) {
    return IconButton(
      tooltip: visible ? 'Masquer le mot de passe' : 'Afficher le mot de passe',
      icon: Icon(visible ? Icons.visibility_off : Icons.visibility),
      onPressed: onPressed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inscription'),
        actions: const [ThemeToggleButton()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                autovalidateMode: _autoMode,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Text(
                      'Créez votre compte EMSI Connect',
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ---- Nom complet
                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      enabled: !_isLoading,
                      decoration: const InputDecoration(
                        labelText: 'Nom complet',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: Validators.fullName,
                    ),
                    const SizedBox(height: 16),

                    // ---- Email
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      enabled: !_isLoading,
                      decoration: const InputDecoration(
                        labelText: 'Adresse email',
                        hintText: 'exemple@emsi.ma',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: Validators.email,
                    ),
                    const SizedBox(height: 16),

                    // ---- Mot de passe
                    TextFormField(
                      controller: _passwordController,
                      obscureText: !_showPassword,
                      textInputAction: TextInputAction.next,
                      enabled: !_isLoading,
                      decoration: InputDecoration(
                        labelText: 'Mot de passe',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: _eyeButton(
                          visible: _showPassword,
                          onPressed: () =>
                              setState(() => _showPassword = !_showPassword),
                        ),
                      ),
                      validator: Validators.password,
                    ),
                    const SizedBox(height: 16),

                    // ---- Confirmation
                    TextFormField(
                      controller: _confirmController,
                      obscureText: !_showConfirm,
                      textInputAction: TextInputAction.next,
                      enabled: !_isLoading,
                      decoration: InputDecoration(
                        labelText: 'Confirmer le mot de passe',
                        prefixIcon: const Icon(Icons.lock_reset),
                        suffixIcon: _eyeButton(
                          visible: _showConfirm,
                          onPressed: () =>
                              setState(() => _showConfirm = !_showConfirm),
                        ),
                      ),
                      validator: (value) => Validators.confirmation(
                        value,
                        _passwordController.text,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ---- Bonus : téléphone (clavier numérique)
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      enabled: !_isLoading,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Téléphone (facultatif)',
                        hintText: '0612345678',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: Validators.optionalPhone,
                    ),
                    const SizedBox(height: 16),

                    // ---- Bonus : description avec compteur de caractères
                    TextFormField(
                      controller: _descriptionController,
                      maxLength: 200,
                      maxLines: 3,
                      enabled: !_isLoading,
                      textInputAction: TextInputAction.newline,
                      decoration: const InputDecoration(
                        labelText: 'Description (facultatif)',
                        alignLabelWithHint: true,
                        prefixIcon: Padding(
                          padding: EdgeInsets.only(bottom: 48),
                          child: Icon(Icons.notes),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ---- Bouton d'inscription (désactivé pendant le chargement)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submit,
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Créer mon compte'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _isLoading
                          ? null
                          : () => Navigator.of(context).maybePop(),
                      child: const Text('Déjà un compte ? Se connecter'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
