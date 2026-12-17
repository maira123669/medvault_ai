import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import 'drug_interaction_service.dart';

class DrugCheckerScreen extends StatefulWidget {
  const DrugCheckerScreen({super.key});

  @override
  State<DrugCheckerScreen> createState() => _DrugCheckerScreenState();
}

class _DrugCheckerScreenState extends State<DrugCheckerScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(
        child: Text('Please log in to view your medicines.'),
      );
    }

    final medicineStream = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('medicines')
        .snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: medicineStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _messageState(
            Icons.cloud_off_rounded,
            'Unable to load medicines',
            'Check your internet connection and try again.',
            action: TextButton.icon(
              onPressed: () => setState(() {}),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final documents = snapshot.data?.docs ?? [];
        final medicineMap = <String, Map<String, dynamic>>{};

        for (final doc in documents) {
          final data = doc.data();
          final name = data['name']?.toString().trim() ?? '';

          if (name.isNotEmpty) {
            medicineMap.putIfAbsent(name.toLowerCase(), () => {
              'name': name,
              'instructions': data['instructions']?.toString() ?? '',
              'reminderEnabled': data['reminderEnabled'] == true,
            });
          }
        }

        final medicines = medicineMap.values.toList()
          ..sort((a, b) => (a['name'] as String)
              .toLowerCase()
              .compareTo((b['name'] as String).toLowerCase()));

        final names = medicines
            .map((medicine) => medicine['name'] as String)
            .toList();

        final query = _searchQuery.trim().toLowerCase();

        final visibleMedicines = medicines.where((medicine) {
          final name = (medicine['name'] as String).toLowerCase();
          final instructions =
              (medicine['instructions'] as String).toLowerCase();
          return name.contains(query) || instructions.contains(query);
        }).toList();

        return Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  setState(() {});
                  await Future<void>.delayed(
                    const Duration(milliseconds: 500),
                  );
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    _overviewCard(medicines.length),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() => _searchQuery = value);
                      },
                      decoration: InputDecoration(
                        hintText: 'Search your medicines...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchQuery.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                                icon: const Icon(Icons.close),
                              ),
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _sectionTitle(
                      'My Medicines',
                      '${visibleMedicines.length} shown',
                    ),
                    const SizedBox(height: 10),
                    if (medicines.isEmpty)
                      _messageCard(
                        Icons.medication_outlined,
                        'No medicines saved',
                        'Add medicines through the Medicine Reminders tab. '
                            'They will appear here automatically.',
                      )
                    else if (visibleMedicines.isEmpty)
                      _messageCard(
                        Icons.search_off_rounded,
                        'No matching medicines',
                        'Try another medicine name or instruction.',
                      )
                    else
                      ...visibleMedicines.map(_medicineCard),
                    const SizedBox(height: 22),
                    _sectionTitle(
                      'Combination Review',
                      '${names.length < 2 ? 0 : names.length * (names.length - 1) ~/ 2} pairs',
                    ),
                    const SizedBox(height: 10),
                    if (names.length < 2)
                      _messageCard(
                        Icons.info_outline_rounded,
                        'More medicines needed',
                        'Save at least two different medicines to create '
                            'combination reviews.',
                      )
                    else
                      FutureBuilder<List<DrugInteractionResult>>(
                        future: DrugInteractionService.instance
                            .checkMedicines(names),
                        builder: (context, resultSnapshot) {
                          if (resultSnapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Padding(
                              padding: EdgeInsets.all(24),
                              child: Center(
                                child: CircularProgressIndicator(),
                              ),
                            );
                          }

                          if (resultSnapshot.hasError) {
                            return _messageCard(
                              Icons.error_outline,
                              'Review unavailable',
                              'Unable to prepare the medicine combinations. '
                                  'Please try again.',
                            );
                          }

                          final results = resultSnapshot.data ?? [];

                          if (results.isEmpty) {
                            return _messageCard(
                              Icons.info_outline,
                              'No combinations available',
                              'There are no medicine pairs to review.',
                            );
                          }

                          final visibleResults = results.where((result) {
                            if (query.isEmpty) return true;
                            return result.firstMedicine
                                    .toLowerCase()
                                    .contains(query) ||
                                result.secondMedicine
                                    .toLowerCase()
                                    .contains(query);
                          }).toList();

                          if (visibleResults.isEmpty) {
                            return _messageCard(
                              Icons.search_off,
                              'No matching combinations',
                              'Try a different search.',
                            );
                          }

                          return Column(
                            children: visibleResults
                                .map(_interactionCard)
                                .toList(),
                          );
                        },
                      ),
                    const SizedBox(height: 18),
                    _safetyCard(),
                    const SizedBox(height: 16),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => setState(() {}),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Refresh review'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _overviewCard(int count) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.teal, Color(0xFF08796F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 27,
            backgroundColor: Colors.white24,
            child: Icon(
              Icons.medication_liquid_rounded,
              color: Colors.white,
              size: 29,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Drug Interaction Checker',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$count saved medicines in your health vault',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, String trailing) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          trailing,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _medicineCard(Map<String, dynamic> medicine) {
    final name = medicine['name'] as String;
    final instructions = medicine['instructions'] as String;
    final reminderEnabled = medicine['reminderEnabled'] as bool;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 9),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(
          color: AppColors.teal.withValues(alpha: 0.12),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 5,
        ),
        leading: const CircleAvatar(
          backgroundColor: AppColors.pale,
          child: Icon(
            Icons.medication_rounded,
            color: AppColors.teal,
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          instructions.isEmpty ? 'No instructions saved' : instructions,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Icon(
          reminderEnabled
              ? Icons.notifications_active_rounded
              : Icons.notifications_none_rounded,
          color: reminderEnabled ? AppColors.teal : AppColors.muted,
        ),
      ),
    );
  }

  Widget _interactionCard(DrugInteractionResult result) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.orange.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.help_outline_rounded,
                color: Colors.orange,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  DrugInteractionService.instance.riskLabel(result.risk),
                  style: const TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Icon(
                Icons.verified_user_outlined,
                color: AppColors.muted,
                size: 18,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${result.firstMedicine} + ${result.secondMedicine}',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            result.message,
            style: const TextStyle(height: 1.45),
          ),
          const SizedBox(height: 8),
          Text(
            result.recommendation,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Reference: ${result.source}',
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _safetyCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.pale.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.health_and_safety_rounded,
            color: AppColors.teal,
          ),
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Important medical safety notice',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 6),
                Text(
                  'Combinations are currently unverified because no '
                  'clinical interaction database is connected. This does '
                  'not mean a combination is safe. Ask a qualified '
                  'pharmacist or doctor to review your medicines. Do not '
                  'change prescribed treatment based on this screen.',
                  style: TextStyle(height: 1.45, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageCard(
    IconData icon,
    String title,
    String message,
  ) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.pale.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.teal),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                Text(
                  message,
                  style: const TextStyle(height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageState(
    IconData icon,
    String title,
    String message, {
    Widget? action,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: AppColors.teal),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
            if (action != null) action,
          ],
        ),
      ),
    );
  }
}
