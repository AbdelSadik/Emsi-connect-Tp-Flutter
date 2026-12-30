import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../utils/validators.dart';
import '../widgets/theme_toggle_button.dart';
import 'register_page.dart';
import '../theme/app_theme.dart';
import '../widgets/effects.dart';

/// Écran de connexion : authentification réelle via Supabase Auth
/// (email / mot de passe).
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _showPassword = false;
  bool _isLoading = false;

  // Après un premier échec, les erreurs se mettent à jour pendant la saisie.
  AutovalidateMode _autoMode = AutovalidateMode.disabled;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (_isLoading) return; // empêche un 2e appel simultané

    // 1. Validation locale du formulaire avant tout appel à Supabase
    if (!_formKey.currentState!.validate()) {
      setState(() => _autoMode = AutovalidateMode.onUserInteraction);
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 2. Authentification réelle
      await Supabase.instance.client.auth.signInWithPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      // Pas de navigation ici : le StreamBuilder de main.dart détecte la
      // nouvelle session et affiche HomePage tout seul.
    } on AuthException catch (e) {
      if (!mounted) return;
      _showMessage(_authErrorMessage(e));
    } catch (e) {
      if (!mounted) return;
      _showMessage(
        _isNetworkError(e)
            ? 'Problème de connexion réseau. Vérifiez votre internet.'
            : 'Une erreur inattendue est survenue. Réessayez.',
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
    if (code == 'invalid_credentials' ||
        message.contains('invalid login credentials')) {
      return 'Email ou mot de passe incorrect.';
    }
    if (code == 'email_not_confirmed' ||
        message.contains('email not confirmed')) {
      return 'Adresse email non confirmée. Vérifiez votre boîte mail.';
    }
    if (code == 'user_banned') {
      return 'Ce compte a été désactivé.';
    }
    if (code == 'over_request_rate_limit' ||
        code == 'over_email_send_rate_limit' ||
        e.statusCode == '429') {
      return 'Trop de tentatives. Réessayez plus tard.';
    }
    if (code == 'validation_failed' || message.contains('invalid email')) {
      return 'Adresse email invalide.';
    }
    return 'Échec de la connexion. ${e.message}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(28, top + 12, 16, 70),
              decoration: const BoxDecoration(gradient: AppTheme.gradient),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconTheme(
                      data: IconThemeData(color: Colors.white),
                      child: ThemeToggleButton(),
                    ),
                  ),
                  Entrance(child: Icon(Icons.school, size: 54, color: Colors.white)),
                  SizedBox(height: 16),
                  Text('Ravi de vous revoir',
                      style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
                  Text('Connectez-vous à EMSI Connect',
                      style: TextStyle(color: Colors.white70, fontSize: 15)),
                ],
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -36),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 460),
                padding: const EdgeInsets.fromLTRB(22, 30, 22, 16),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(36),
                  boxShadow: const [BoxShadow(color: Color(0x3307402A), blurRadius: 30)],
                ),
                child: Entrance(
                  order: 2,
                  child: Form(
                    key: _formKey,
                    autovalidateMode: _autoMode,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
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

                    // ---- Mot de passe (+ bouton œil)
                    TextFormField(
                      controller: _passwordController,
                      obscureText: !_showPassword,
                      textInputAction: TextInputAction.done,
                      enabled: !_isLoading,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Mot de passe',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _showPassword
                              ? 'Masquer le mot de passe'
                              : 'Afficher le mot de passe',
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setState(() => _showPassword = !_showPassword);
                          },
                        ),
                      ),
                      validator: Validators.password,
                    ),
                    const SizedBox(height: 24),

                    // ---- Bouton de connexion (spinner pendant l'appel)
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
                            : const Text('Se connecter'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _isLoading
                          ? null
                          : () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const RegisterPage(),
                                ),
                              );
                            },
                      child: const Text(
                        'Pas encore de compte ? Créer un compte',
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
      ),
    );
  }
}
