import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_colors.dart';

class NotificationCenterScreen extends StatelessWidget {
  const NotificationCenterScreen({super.key});

  DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  String _formatDate(dynamic value) {
    final date = _date(value);
    if (date == null) return 'Date unavailable';
    return DateFormat('dd MMM yyyy, hh:mm a').format(date.toLocal());
  }

  Widget _section(String title, IconData icon, List<Widget> items) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.teal, size: 21),
              const SizedBox(width: 9),
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.dark,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Nothing to show here yet.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            )
          else
            ...items,
        ],
      ),
    );
  }

  Widget _entry({
    required IconData icon,
    required String title,
    required String subtitle,
    Color color = AppColors.teal,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 2),
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.10),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.dark,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          color: AppColors.muted,
          fontSize: 12,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in to view notifications.')),
      );
    }

    final userRef =
        FirebaseFirestore.instance.collection('users').doc(user.uid);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.dark,
        elevation: 0,
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: userRef.collection('medicines').snapshots(),
        builder: (context, medicineSnapshot) {
          if (medicineSnapshot.hasError) {
            return const Center(child: Text('Could not load reminders.'));
          }

          if (!medicineSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.teal),
            );
          }

          final medicineItems = medicineSnapshot.data!.docs
              .where((doc) => doc.data()['reminderEnabled'] == true)
              .map((doc) {
            final data = doc.data();
            final name = (data['name'] ?? 'Medicine').toString();
            final time = (data['reminderTimeStr'] ?? '').toString();

            return _entry(
              icon: Icons.medication_outlined,
              title: name,
              subtitle: time.isEmpty ? 'Daily medicine reminder' : 'Daily at $time',
            );
          }).toList();

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: userRef.collection('appointments').snapshots(),
            builder: (context, appointmentSnapshot) {
              if (appointmentSnapshot.hasError) {
                return const Center(
                  child: Text('Could not load appointments.'),
                );
              }

              if (!appointmentSnapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.teal),
                );
              }

              final now = DateTime.now();
              final appointments = appointmentSnapshot.data!.docs.where((doc) {
                final data = doc.data();
                final date = _date(data['dateTime']);
                return data['status'] == 'Upcoming' &&
                    date != null &&
                    !date.isBefore(now);
              }).toList()
                ..sort((a, b) {
                  return _date(a.data()['dateTime'])!
                      .compareTo(_date(b.data()['dateTime'])!);
                });

              final appointmentItems = appointments.map((doc) {
                final data = doc.data();
                final doctor = (data['doctorName'] ?? 'Doctor').toString();

                return _entry(
                  icon: Icons.calendar_month_outlined,
                  title: 'Appointment with $doctor',
                  subtitle: _formatDate(data['dateTime']),
                );
              }).toList();

              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: userRef
                    .collection('medicine_doses')
                    .orderBy('recordedAt', descending: true)
                    .limit(20)
                    .snapshots(),
                builder: (context, doseSnapshot) {
                  if (doseSnapshot.hasError) {
                    return const Center(
                      child: Text('Could not load dose updates.'),
                    );
                  }

                  if (!doseSnapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.teal),
                    );
                  }

                  final doseItems = doseSnapshot.data!.docs.map((doc) {
                    final data = doc.data();
                    final status = (data['status'] ?? '').toString();
                    final taken = status == 'taken';
                    final name =
                        (data['medicineName'] ?? 'Medicine').toString();

                    return _entry(
                      icon: taken
                          ? Icons.check_circle_outline
                          : Icons.skip_next_outlined,
                      title: '$name — ${taken ? 'Taken' : 'Skipped'}',
                      subtitle: 'Dose date: ${data['scheduledDate'] ?? 'Unknown'}',
                      color: taken ? AppColors.teal : AppColors.red,
                    );
                  }).toList();

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 35),
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () async {
                            try {
                              final unread = await userRef
                                  .collection('notifications')
                                  .where('read', isEqualTo: false)
                                  .get();

                              final docs = unread.docs;

                              for (var i = 0; i < docs.length; i += 500) {
                                final batch =
                                    FirebaseFirestore.instance.batch();
                                final end = (i + 500 < docs.length)
                                    ? i + 500
                                    : docs.length;

                                for (var j = i; j < end; j++) {
                                  batch.update(docs[j].reference, {
                                    'read': true,
                                  });
                                }

                                await batch.commit();
                              }

                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('All notifications marked as read.'),
                                  ),
                                );
                              }
                            } catch (e) {
                              debugPrint('Mark all as read error: $e');
                            }
                          },
                          icon: const Icon(Icons.done_all_rounded),
                          label: const Text('Mark All as Read'),
                        ),
                      ),
                      _section(
                        'Upcoming Medicine Reminders',
                        Icons.medication_outlined,
                        medicineItems,
                      ),
                      _section(
                        'Upcoming Appointments',
                        Icons.calendar_month_outlined,
                        appointmentItems,
                      ),
                      _section(
                        'Recent Dose Updates',
                        Icons.history_rounded,
                        doseItems,
                      ),
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: userRef
                            .collection('notifications')
                            .orderBy('createdAt', descending: true)
                            .limit(30)
                            .snapshots(),
                        builder: (context, historySnapshot) {
                          if (historySnapshot.hasError) {
                            return _section(
                              'Recent Activity',
                              Icons.notifications_active_outlined,
                              [
                                const Text('Could not load notification history.'),
                              ],
                            );
                          }

                          if (!historySnapshot.hasData) {
                            return const Padding(
                              padding: EdgeInsets.all(12),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.teal,
                                ),
                              ),
                            );
                          }

                          final historyItems =
                              historySnapshot.data!.docs.map((doc) {
                            final data = doc.data();
                            final isRead = data['read'] == true;
                            final title =
                                (data['title'] ?? 'Notification').toString();
                            final body =
                                (data['body'] ?? '').toString();

                            return ListTile(
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 2),
                              leading: CircleAvatar(
                                backgroundColor:
                                    AppColors.teal.withValues(alpha: 0.10),
                                child: Icon(
                                  isRead
                                      ? Icons.notifications_none_rounded
                                      : Icons.notifications_active_rounded,
                                  color: AppColors.teal,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                title,
                                style: TextStyle(
                                  color: AppColors.dark,
                                  fontSize: 14,
                                  fontWeight: isRead
                                      ? FontWeight.w600
                                      : FontWeight.w800,
                                ),
                              ),
                              subtitle: Text(
                                body.isEmpty
                                    ? _formatDate(data['createdAt'])
                                    : '$body\n${_formatDate(data['createdAt'])}',
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                              trailing: isRead
                                  ? null
                                  : const Icon(
                                      Icons.circle,
                                      color: AppColors.teal,
                                      size: 9,
                                    ),
                              onTap: isRead
                                  ? null
                                  : () async {
                                      try {
                                        await doc.reference.update({
                                          'read': true,
                                        });
                                      } catch (e) {
                                        debugPrint(
                                          'Could not mark notification as read: $e',
                                        );
                                      }
                                    },
                            );
                          }).toList();

                          return _section(
                            'Recent Activity',
                            Icons.notifications_active_outlined,
                            historyItems,
                          );
                        },
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 5),
                        child: Text(
                          'Reminder schedules are read from your saved medicines. '
                          'Dose updates appear after you mark a dose Taken or Skipped.',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}


