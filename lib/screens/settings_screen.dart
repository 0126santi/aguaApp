import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:agua_app/services/settings_service.dart';
import 'package:agua_app/services/notification_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:agua_app/screens/profile_screen.dart';
import 'package:agua_app/services/auth_service.dart';
import 'package:agua_app/services/firestore_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _glassController;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsService>();
    _glassController = TextEditingController(text: settings.glassMl.toString());
  }

  @override
  void dispose() {
    _glassController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final notifications = context.read<NotificationService>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Profile entry
        Builder(builder: (context) {
          final auth = context.watch<AuthService>();
          final fs = context.read<FirestoreService>();
          final uid = auth.user?.uid;
          if (uid == null) return const SizedBox.shrink();
          return StreamBuilder(
            stream: fs.streamUserDoc(uid),
            builder: (context, snapshot) {
              final data =
                  (snapshot.data?.data() ?? {}) as Map<String, dynamic>;
              final displayName = (data['displayName'] as String?)?.trim();
              final username = (data['username'] as String?)?.trim();
              final subtitle = [
                if (displayName != null && displayName.isNotEmpty) displayName,
                if (username != null && username.isNotEmpty) '@$username',
              ].join(' · ');
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: const Text('Perfil'),
                  subtitle: subtitle.isEmpty
                      ? const Text('Completa tu perfil')
                      : Text(subtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ProfileScreen()),
                    );
                  },
                ),
              );
            },
          );
        }),
        const SizedBox(height: 8),
        Text('Preferencias', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),

        // Glass size
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tamaño del vaso (ml)',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _glassController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          hintText: 'Ej: 250',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: () async {
                        final value = int.tryParse(_glassController.text);
                        if (value == null || value <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Ingresa un número válido.')),
                          );
                          return;
                        }
                        await settings.setGlassMl(value);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(
                                  'Tamaño del vaso actualizado a ${settings.glassMl} ml')),
                        );
                      },
                      child: const Text('Guardar'),
                    )
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Notifications
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Recordatorios',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                SwitchListTile(
                  title: const Text('Activar recordatorios'),
                  subtitle: Text(
                    settings.reminderTimes.isNotEmpty
                        ? 'Se enviarán a horas específicas: ${settings.reminderTimes.join(', ')}'
                        : 'Modo por hora (cada ${settings.reminderHours} h)',
                  ),
                  value: settings.remindersEnabled,
                  onChanged: (v) async {
                    try {
                      if (v) {
                        // Pide permiso primero
                        final result = await Permission.notification.request();
                        if (!result.isGranted) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'Permiso de notificaciones denegado. Habilítalo en Ajustes.')),
                            );
                          }
                          await settings.setRemindersEnabled(false);
                          return;
                        }
                        if (settings.reminderTimes.isNotEmpty) {
                          await notifications
                              .scheduleDailyAtTimes(settings.reminderTimes);
                        } else {
                          await notifications.enableHourlyReminders();
                        }
                        await settings.setRemindersEnabled(true);
                      } else {
                        await notifications.disableReminders();
                        await settings.setRemindersEnabled(false);
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(
                                  'No se pudo programar los recordatorios: $e')),
                        );
                      }
                    }
                  },
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton(
                      onPressed: () async {
                        await openAppSettings();
                      },
                      child: const Text('Abrir ajustes del sistema'),
                    ),
                    OutlinedButton(
                      onPressed: () async {
                        await notifications.openExactAlarmSettings();
                      },
                      child: const Text('Permitir recordatorios'),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Si defines horas específicas, se usarán en lugar del modo por hora.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],
                )
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Specific times
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Horas específicas (diarias)',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                // Vista previa eliminada: solo se muestran las horas configuradas como chips
                if (settings.reminderTimes.isEmpty)
                  const Text('No hay horas configuradas.'),
                if (settings.reminderTimes.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in settings.reminderTimes)
                        Chip(
                          label: Text(t),
                          onDeleted: () async {
                            await settings.removeReminderTime(t);
                            if (settings.remindersEnabled) {
                              if (settings.reminderTimes.isNotEmpty) {
                                await notifications.scheduleDailyAtTimes(
                                    settings.reminderTimes);
                              } else {
                                await notifications.enableHourlyReminders();
                              }
                            }
                          },
                        )
                    ],
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.now(),
                      helpText: 'Selecciona la hora',
                    );
                    if (picked == null) return;
                    final hh = picked.hour.toString().padLeft(2, '0');
                    final mm = picked.minute.toString().padLeft(2, '0');
                    final timeStr = '$hh:$mm';
                    await settings.addReminderTime(timeStr);
                    if (settings.remindersEnabled) {
                      await notifications
                          .scheduleDailyAtTimes(settings.reminderTimes);
                    }
                  },
                  icon: const Icon(Icons.add_alarm),
                  label: const Text('Añadir hora'),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Consejo: añade 3-5 horarios a lo largo del día.',
                  style: TextStyle(color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
