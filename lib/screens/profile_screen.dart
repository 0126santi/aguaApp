import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _displayNameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _displayNameCtrl.dispose();
    _usernameCtrl.dispose();
    super.dispose();
  }

  String? _validateUsername(String raw) {
    final u = raw.trim().toLowerCase();
    final re = RegExp(r'^[a-z0-9_]{3,20}$');
    if (u.isEmpty) return 'El username no puede estar vacío';
    if (!re.hasMatch(u)) {
      return 'Username inválido';
    }
    return null;
  }

  Future<void> _save() async {
    final auth = context.read<AuthService>();
    final fs = context.read<FirestoreService>();
    final uid = auth.user?.uid;
    if (uid == null) return;

    final displayName = _displayNameCtrl.text.trim();
    final usernameRaw = _usernameCtrl.text.trim().toLowerCase();
    final err = _validateUsername(usernameRaw);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }

    setState(() => _loading = true);
    try {
      // Ensure unique username (allow if unchanged)
      final userDoc = await fs.getUserDoc(uid);
      final currentUsername = userDoc.data()?['username'] as String?;
      if (currentUsername != usernameRaw) {
        final taken = await fs.isUsernameTaken(usernameRaw, excludeUid: uid);
        if (taken) {
          throw Exception('Ese username ya está en uso.');
        }
      }

      await fs.updateUserProfile(
        uid: uid,
        displayName: displayName,
        username: usernameRaw,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perfil actualizado')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo guardar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final uid = auth.user?.uid;
    final fs = context.read<FirestoreService>();

    if (uid == null) {
      return const Scaffold(body: Center(child: Text('No authenticated user')));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: fs.streamUserDoc(uid),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snap.data!.data() ?? {};
          final displayName = data['displayName'] as String? ?? '';
          final username = data['username'] as String? ?? '';

          _displayNameCtrl.value = TextEditingValue(
              text: displayName, selection: _displayNameCtrl.selection);
          _usernameCtrl.value = TextEditingValue(
              text: username, selection: _usernameCtrl.selection);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                TextField(
                  controller: _displayNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _usernameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _loading ? null : _save,
                  child: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Guardar cambios'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
