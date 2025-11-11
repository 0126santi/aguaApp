import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final _usernameCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendInvite() async {
    final auth = context.read<AuthService>();
    final fs = context.read<FirestoreService>();
    final uid = auth.user?.uid;
    if (uid == null) return;
    final username = _usernameCtrl.text.trim().toLowerCase();
    if (username.isEmpty) return;
    setState(() => _sending = true);
    try {
      await fs.sendFriendRequest(fromUid: uid, toUsername: username);
      if (mounted) {
        _usernameCtrl.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invitación enviada')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final fs = context.read<FirestoreService>();
    final uid = auth.user?.uid;
    if (uid == null) {
      return const Center(child: Text('No authenticated user'));
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Invitar por username',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _usernameCtrl,
                  decoration: const InputDecoration(
                    hintText: '',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _sending ? null : _sendInvite,
                icon: _sending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send),
                label: const Text('Enviar'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  const TabBar(tabs: [
                    Tab(text: 'Solicitudes'),
                    Tab(text: 'Amigos'),
                  ]),
                  Expanded(
                    child: TabBarView(children: [
                      // Pending requests
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: fs.streamIncomingFriendRequests(uid),
                        builder: (context, snap) {
                          if (snap.hasError) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Text(
                                  'No se pudieron cargar las solicitudes.\n${snap.error}',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            );
                          }
                          if (snap.connectionState == ConnectionState.waiting) {
                            // Mostrar estado amable en lugar de spinner infinito
                            return const Center(
                                child: Text('Cargando solicitudes...'));
                          }
                          final docs = List<
                                  QueryDocumentSnapshot<
                                      Map<String, dynamic>>>.from(
                              snap.data?.docs ?? const []);
                          // Ordenar por createdAt DESC en cliente para evitar índice compuesto
                          docs.sort((a, b) {
                            final at = a.data()['createdAt'];
                            final bt = b.data()['createdAt'];
                            final aTs = at is Timestamp ? at : null;
                            final bTs = bt is Timestamp ? bt : null;
                            if (aTs == null && bTs == null) return 0;
                            if (aTs == null) return 1; // nulls al final
                            if (bTs == null) return -1;
                            return bTs.compareTo(aTs); // DESC
                          });
                          if (docs.isEmpty) {
                            return const Center(
                                child: Text('No tienes solicitudes.'));
                          }
                          return ListView.separated(
                            itemCount: docs.length,
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (context, index) {
                              final d = docs[index];
                              final fromUid = d['fromUid'] as String?;
                              return _RequestTile(
                                  requestId: d.id, fromUid: fromUid ?? '');
                            },
                          );
                        },
                      ),
                      // Friends list
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: fs.streamFriends(uid),
                        builder: (context, snap) {
                          if (!snap.hasData) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }
                          final friends =
                              snap.data!.docs.map((e) => e.id).toList();
                          if (friends.isEmpty) {
                            return const Center(
                                child: Text('Aún no tienes amigos.'));
                          }
                          return ListView.separated(
                            itemCount: friends.length,
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (context, index) =>
                                _FriendRow(uid: friends[index]),
                          );
                        },
                      ),
                    ]),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}

class _RequestTile extends StatelessWidget {
  final String requestId;
  final String fromUid;
  const _RequestTile({required this.requestId, required this.fromUid});

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: fs.getUserDoc(fromUid),
      builder: (context, snap) {
        final data = snap.data?.data();
        final name = data?['displayName'] as String?;
        final username = data?['username'] as String?;
        return ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title:
              Text(name?.isNotEmpty == true ? name! : (username ?? 'Usuario')),
          subtitle: username != null ? Text('@$username') : null,
          trailing: Wrap(spacing: 8, children: [
            OutlinedButton(
              onPressed: () async {
                try {
                  await fs.acceptFriendRequest(requestId);
                } catch (e) {
                  // ignore: use_build_context_synchronously
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              },
              child: const Text('Aceptar'),
            ),
            TextButton(
              onPressed: () async {
                try {
                  await fs.declineFriendRequest(requestId);
                } catch (e) {
                  // ignore: use_build_context_synchronously
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              },
              child: const Text('Rechazar'),
            ),
          ]),
        );
      },
    );
  }
}

class _FriendRow extends StatelessWidget {
  final String uid;
  const _FriendRow({required this.uid});

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();
    return FutureBuilder<List>(
      future: Future.wait([
        fs.getUserDoc(uid),
        fs.getTodayMl(uid),
      ]),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const ListTile(
            leading: CircleAvatar(child: Icon(Icons.person)),
            title: Text('Cargando...'),
          );
        }
        final userSnap =
            snap.data![0] as DocumentSnapshot<Map<String, dynamic>>;
        final ml = snap.data![1] as int;
        final data = userSnap.data() ?? {};
        final name = data['displayName'] as String?;
        final username = data['username'] as String?;
        final liters = (ml / 1000).clamp(0, 2).toStringAsFixed(2);
        return ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title:
              Text(name?.isNotEmpty == true ? name! : (username ?? 'Usuario')),
          subtitle: Text('@${username ?? 'anon'} · Hoy: $liters L'),
          trailing: SizedBox(
            width: 80,
            child: LinearProgressIndicator(
              value: (ml / 2000).clamp(0.0, 1.0),
              minHeight: 8,
            ),
          ),
        );
      },
    );
  }
}
