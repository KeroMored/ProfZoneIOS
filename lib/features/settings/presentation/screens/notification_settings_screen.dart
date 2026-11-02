// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerSettingsCard;
import '../../data/models/settings_model.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';

class NotificationSettingsScreen extends StatefulWidget {
  final String userId;

  const NotificationSettingsScreen({
    super.key,
    required this.userId,
  });

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  final _cubit = getIt<SettingsCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.loadSettings(widget.userId);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
          title: Text(
            'Notification Settings',
            style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: BlocBuilder<SettingsCubit, SettingsState>(
          builder: (context, state) {
            if (state is SettingsLoading) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: List.generate(
                    4,
                    (index) => Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: ShimmerSettingsCard(),
                    ),
                  ),
                ),
              );
            }

            if (state is SettingsLoaded || state is SettingsUpdated) {
              final settings = state is SettingsLoaded
                  ? state.settings
                  : (state as SettingsUpdated).settings;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Card(
                      child: SwitchListTile(
                        title: const Text('Enable Notifications'),
                        subtitle: const Text('Turn all notifications on/off'),
                        value: settings.notificationsEnabled,
                        onChanged: (value) => _cubit.updateNotifications(
                          enabled: value,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (settings.notificationsEnabled) ...[
                      _buildSectionTitle('Notification Frequency'),
                      Card(
                        child: Column(
                          children: [
                            RadioListTile<NotificationFrequency>(
                              title: const Text('All Notifications'),
                              subtitle: const Text('Receive all notifications'),
                              value: NotificationFrequency.all,
                              groupValue: settings.notificationFrequency,
                              onChanged: (value) => _cubit.updateNotifications(
                                frequency: value,
                              ),
                            ),
                            const Divider(height: 1),
                            RadioListTile<NotificationFrequency>(
                              title: const Text('Important Only'),
                              subtitle: const Text('Only critical notifications'),
                              value: NotificationFrequency.important,
                              groupValue: settings.notificationFrequency,
                              onChanged: (value) => _cubit.updateNotifications(
                                frequency: value,
                              ),
                            ),
                            const Divider(height: 1),
                            RadioListTile<NotificationFrequency>(
                              title: const Text('None'),
                              subtitle: const Text('No notifications'),
                              value: NotificationFrequency.none,
                              groupValue: settings.notificationFrequency,
                              onChanged: (value) => _cubit.updateNotifications(
                                frequency: value,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildSectionTitle('Notification Types'),
                      Card(
                        child: Column(
                          children: [
                            SwitchListTile(
                              title: const Text('Push Notifications'),
                              subtitle: const Text('In-app notifications'),
                              value: settings.pushNotifications,
                              onChanged: (value) => _cubit.updateNotifications(
                                push: value,
                              ),
                            ),
                            const Divider(height: 1),
                            SwitchListTile(
                              title: const Text('Email Notifications'),
                              subtitle: const Text('Email alerts'),
                              value: settings.emailNotifications,
                              onChanged: (value) => _cubit.updateNotifications(
                                email: value,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildSectionTitle('Reminders'),
                      Card(
                        child: Column(
                          children: [
                            SwitchListTile(
                              title: const Text('Attendance Reminders'),
                              subtitle: const Text('Session start notifications'),
                              value: settings.attendanceReminders,
                              onChanged: (value) => _cubit.updateNotifications(
                                attendance: value,
                              ),
                            ),
                            const Divider(height: 1),
                            SwitchListTile(
                              title: const Text('Payment Reminders'),
                              subtitle: const Text('Payment due notifications'),
                              value: settings.paymentReminders,
                              onChanged: (value) => _cubit.updateNotifications(
                                payment: value,
                              ),
                            ),
                            const Divider(height: 1),
                            SwitchListTile(
                              title: const Text('Homework Reminders'),
                              subtitle: const Text('Deadline notifications'),
                              value: settings.homeworkReminders,
                              onChanged: (value) => _cubit.updateNotifications(
                                homework: value,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildSectionTitle('Sound & Vibration'),
                      Card(
                        child: Column(
                          children: [
                            SwitchListTile(
                              title: const Text('Sound'),
                              subtitle: const Text('Play notification sound'),
                              value: settings.soundEnabled,
                              onChanged: (value) =>
                                  _cubit.updateSoundAndVibration(sound: value),
                            ),
                            const Divider(height: 1),
                            SwitchListTile(
                              title: const Text('Vibration'),
                              subtitle: const Text('Vibrate on notifications'),
                              value: settings.vibrationEnabled,
                              onChanged: (value) => _cubit.updateSoundAndVibration(
                                vibration: value,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }

            return const SizedBox();
          },
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey[600],
        ),
      ),
    );
  }
}

