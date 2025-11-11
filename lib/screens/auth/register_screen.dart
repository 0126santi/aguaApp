import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sign_in_button/sign_in_button.dart';
import '../../utils/error_messages.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = context.read<AuthService>();
      final fs = FirestoreService();

      // Gather and validate inputs
      final name = _nameCtrl.text.trim();
      final email = _emailCtrl.text.trim();
      final pass = _passCtrl.text;
      final username = _usernameCtrl.text.trim().toLowerCase();

      if (username.isEmpty) {
        throw Exception('Elige un username.');
      }
      final usernamePattern = RegExp(r'^[a-z0-9_]{3,20}$');
      if (!usernamePattern.hasMatch(username)) {
        throw Exception(
            'Username inválido. Usa 3-20 caracteres: minúsculas, números o _');
      }
      // Ensure uniqueness before registering the account
      if (await fs.isUsernameTaken(username)) {
        throw Exception('Ese username ya está en uso. Elige otro.');
      }
      // Register with a timeout to avoid hanging indefinitely
      final cred = await auth
          .register(email, pass)
          .timeout(const Duration(seconds: 15), onTimeout: () {
        throw Exception('Registro timed out. Revisa tu conexión.');
      });

      final uid = cred.user?.uid;
      // Pop the register screen immediately after successful auth so the app
      // can react to the auth state. Create the user doc in background so we
      // don't block the UI if Firestore write is slow or stuck.
      if (mounted) Navigator.of(context).pop();

      if (uid != null) {
        // run creation in background and report errors via SnackBar (if possible)
        fs
            .createUserDoc(
                uid: uid, email: email, displayName: name, username: username)
            .timeout(const Duration(seconds: 12))
            .catchError((e) {
          final err = e?.toString() ?? 'Error al crear doc de usuario';
          // Try to show a SnackBar; if context is no longer mounted, log instead
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('No se pudo crear perfil: $err'),
              backgroundColor: Colors.orangeAccent,
            ));
          } else {
            // fallback to console log
            // ignore: avoid_print
            print('createUserDoc failed after register: $err');
          }
        });
      }
      // on success, AuthService listener will update app state
    } catch (e) {
      final err = authErrorMessage(e, isLogin: false);
      setState(() {
        _error = err;
      });
      // show SnackBar for immediate feedback
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Registro falló: $err'),
          backgroundColor: Colors.redAccent,
        ));
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Crear cuenta',
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                )),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nombre (opcional)',
                        hintText: 'Tu nombre',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _usernameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Username',
                        hintText: 'minúsculas, números o _',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        hintText: 'tu@email.com',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Contraseña',
                        hintText: '••••••••',
                      ),
                      obscureText: true,
                    ),
                    const SizedBox(height: 12),
                    if (_error != null)
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Crear cuenta'),
                    ),
                    const SizedBox(height: 16),
                    Row(children: const [
                      Expanded(child: Divider()),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8.0),
                        child: Text('o continuar con'),
                      ),
                      Expanded(child: Divider()),
                    ]),
                    const SizedBox(height: 12),
                    SignInButton(
                      Buttons.google,
                      text: 'Continuar con Google',
                      onPressed: () {
                        if (_loading) return;
                        () async {
                          setState(() => _loading = true);
                          try {
                            final auth = context.read<AuthService>();
                            final cred = await auth.signInWithGoogle();
                            // Si el login con Google fue exitoso, cerrar esta pantalla
                            if (cred != null && mounted) {
                              Navigator.of(context).pop();
                            }
                          } catch (e) {
                            if (mounted) {
                              setState(() =>
                                  _error = authErrorMessage(e, isLogin: true));
                            }
                          } finally {
                            if (mounted) setState(() => _loading = false);
                          }
                        }();
                      },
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
