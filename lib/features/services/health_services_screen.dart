import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/hospital_finder_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/nursing_service.dart';

class HealthServicesScreen extends StatefulWidget {
  const HealthServicesScreen({super.key});

  @override
  State<HealthServicesScreen> createState() => _HealthServicesScreenState();
}

class _HealthServicesScreenState extends State<HealthServicesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Healthcare Services',
          style: TextStyle(
            color: AppColors.dark,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.teal,
          unselectedLabelColor: AppColors.muted,
          indicatorColor: AppColors.teal,
          indicatorWeight: 3,
          labelStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          tabs: const [
            Tab(
              text: 'Nearby Hospitals',
              icon: Icon(Icons.local_hospital_rounded, size: 20),
            ),
            Tab(
              text: 'Home Nursing',
              icon: Icon(Icons.medical_services_rounded, size: 20),
            ),
            Tab(
              text: 'Medicine Reminders',
              icon: Icon(Icons.medication_rounded, size: 20),
            ),
            Tab(
              text: 'Emergency Rescue',
              icon: Icon(Icons.emergency_rounded, size: 20),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _NearbyHospitalsTab(),
          _HomeNursingTab(),
          _MedicineRemindersTab(),
          _EmergencyRescueTab(),
        ],
      ),
    );
  }
}

// ============================================================
// 1. NEARBY HOSPITALS TAB (OPENSTREETMAP OVERPASS API + GEOLOCATOR)
// ============================================================

class _NearbyHospitalsTab extends StatefulWidget {
  const _NearbyHospitalsTab();

  @override
  State<_NearbyHospitalsTab> createState() => _NearbyHospitalsTabState();
}

class _NearbyHospitalsTabState extends State<_NearbyHospitalsTab> {
  bool _loading = false;
  String? _errorMessage;
  List<HospitalItem> _hospitals = [];
  Position? _currentPosition;

  @override
  void initState() {
    super.initState();
    _fetchHospitals();
  }

  Future<void> _fetchHospitals() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final pos = await HospitalFinderService.getCurrentLocation();
      _currentPosition = pos;

      if (pos == null) {
        throw Exception('Location unavailable.');
      }

      final results = await HospitalFinderService.fetchNearbyHospitals(
        pos.latitude,
        pos.longitude,
      );

      if (mounted) {
        setState(() {
          _hospitals = results;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception: ', '');
          _loading = false;
        });
      }
    }
  }

  void _openGeneralMap() {
    if (_currentPosition != null) {
      HospitalFinderService.openGeneralHospitalMap(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppColors.teal),
            SizedBox(height: 16),
            Text(
              'Detecting location & searching nearby hospitals...',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.location_off_rounded,
                size: 54,
                color: AppColors.muted,
              ),
              const SizedBox(height: 16),
              const Text(
                'Location or Network Issue',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.dark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _fetchHospitals,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text(
                  'Try Again',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: FilledButton.styleFrom(backgroundColor: AppColors.teal),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.teal,
      onRefresh: _fetchHospitals,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 40),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          // CLICKABLE OPENSTREETMAP HEADER BANNER
          Material(
            color: AppColors.pale,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: _openGeneralMap,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.teal,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.map_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'OpenStreetMap Hospital Finder',
                            style: TextStyle(
                              color: AppColors.dark,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _currentPosition != null
                                ? 'Tap to view live map around current location'
                                : 'Real OpenStreetMap hospital data',
                            style: const TextStyle(
                              color: AppColors.teal,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _fetchHospitals,
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: AppColors.dark,
                      ),
                      tooltip: 'Refresh nearby hospitals',
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '${_hospitals.length} NEARBY HOSPITALS FOUND',
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          if (_hospitals.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.local_hospital_outlined,
                    size: 48,
                    color: AppColors.muted,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'No nearby hospitals found',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'No OpenStreetMap hospital nodes were found within 15 km of your location.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _openGeneralMap,
                    icon: const Icon(Icons.map_rounded),
                    label: const Text('Search Map Directly'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.teal,
                    ),
                  ),
                ],
              ),
            )
          else
            ..._hospitals.map((hospital) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A000000),
                      blurRadius: 14,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.pale,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.local_hospital_rounded,
                            color: AppColors.teal,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hospital.name,
                                style: const TextStyle(
                                  color: AppColors.dark,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                hospital.address,
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.pale,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${hospital.distanceInKm.toStringAsFixed(1)} km',
                            style: const TextStyle(
                              color: AppColors.teal,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (hospital.phone != null &&
                            hospital.phone!.isNotEmpty)
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  HospitalFinderService.callPhoneNumber(
                                    hospital.phone!,
                                  ),
                              icon: const Icon(Icons.call_rounded, size: 16),
                              label: Text(
                                'Call (${hospital.phone!})',
                                overflow: TextOverflow.ellipsis,
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.teal,
                                side: const BorderSide(color: AppColors.border),
                              ),
                            ),
                          ),
                        if (hospital.phone != null &&
                            hospital.phone!.isNotEmpty)
                          const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () =>
                                HospitalFinderService.openMapDirections(
                                  hospital.lat,
                                  hospital.lon,
                                  hospital.name,
                                ),
                            icon: const Icon(
                              Icons.directions_rounded,
                              size: 16,
                            ),
                            label: const Text('Directions'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.teal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

// ============================================================
// 2. HOME NURSING REQUEST TAB
// ============================================================

class _HomeNursingTab extends StatefulWidget {
  const _HomeNursingTab();

  @override
  State<_HomeNursingTab> createState() => _HomeNursingTabState();
}

class _HomeNursingTabState extends State<_HomeNursingTab> {
  final NursingService _service = NursingService();
  final _formKey = GlobalKey<FormState>();

  final _patientNameController = TextEditingController();
  final _contactController = TextEditingController();
  final _addressController = TextEditingController();
  final _dateController = TextEditingController();
  final _timeController = TextEditingController();
  final _notesController = TextEditingController();

  String _careRequirement = 'General Elderly Care';
  bool _submitting = false;

  final List<String> _careTypes = [
    'General Elderly Care',
    'Post-Surgery Recovery',
    'Wound Care & Dressing',
    'IV Therapy & Injections',
    'Vital Signs Monitoring',
    'Specialized ICU Nursing',
  ];

  @override
  void dispose() {
    _patientNameController.dispose();
    _contactController.dispose();
    _addressController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);

    try {
      await _service.submitNursingRequest(
        careRequirement: _careRequirement,
        patientName: _patientNameController.text,
        contactNumber: _contactController.text,
        address: _addressController.text,
        preferredDate: _dateController.text,
        preferredTime: _timeController.text,
        notes: _notesController.text,
      );

      _patientNameController.clear();
      _contactController.clear();
      _addressController.clear();
      _dateController.clear();
      _timeController.clear();
      _notesController.clear();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Home nursing request submitted! Saved under Pending Confirmation.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to submit request: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _cancelRequest(String id) async {
    await _service.cancelNursingRequest(id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nursing request cancelled.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // DISCLAIMER CARD
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.pale,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.teal,
                  size: 20,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Saving a request logs your care requirements in your vault. Final nurse confirmation occurs via direct provider contact.',
                    style: TextStyle(
                      color: AppColors.dark,
                      fontSize: 11,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // FORM
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 14,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'REQUEST HOME NURSING',
                    style: TextStyle(
                      color: AppColors.dark,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 14),

                  _label('CARE REQUIREMENT'),
                  DropdownButtonFormField<String>(
                    value: _careRequirement,
                    decoration: _inputDecoration(
                      'Select Care Type',
                      Icons.medical_services_outlined,
                    ),
                    items: _careTypes
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _careRequirement = val);
                    },
                  ),
                  const SizedBox(height: 14),

                  _label('PATIENT / CONTACT NAME'),
                  TextFormField(
                    controller: _patientNameController,
                    decoration: _inputDecoration(
                      'e.g. Ali Ahmed',
                      Icons.person_outline,
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Enter patient or contact name.'
                        : null,
                  ),
                  const SizedBox(height: 14),

                  _label('CONTACT PHONE NUMBER'),
                  TextFormField(
                    controller: _contactController,
                    keyboardType: TextInputType.phone,
                    decoration: _inputDecoration(
                      'e.g. 0300 1234567',
                      Icons.phone_outlined,
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Enter phone number.'
                        : null,
                  ),
                  const SizedBox(height: 14),

                  _label('HOME ADDRESS'),
                  TextFormField(
                    controller: _addressController,
                    decoration: _inputDecoration(
                      'e.g. House 12, Street 4, Sector G-9, Islamabad',
                      Icons.home_outlined,
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Enter home address.'
                        : null,
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('PREFERRED DATE'),
                            TextFormField(
                              controller: _dateController,
                              decoration: _inputDecoration(
                                'e.g. 15 Dec',
                                Icons.calendar_today_outlined,
                              ),
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Enter date.'
                                  : null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('PREFERRED TIME'),
                            TextFormField(
                              controller: _timeController,
                              decoration: _inputDecoration(
                                'e.g. 10:00 AM',
                                Icons.access_time_outlined,
                              ),
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Enter time.'
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  _label('ADDITIONAL NOTES (OPTIONAL)'),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 2,
                    decoration: _inputDecoration(
                      'e.g. Patient requires assistance with mobility',
                      Icons.notes_outlined,
                    ),
                  ),
                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _submitting ? null : _submitRequest,
                      icon: _submitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.send_rounded),
                      label: const Text(
                        'Submit Nursing Request',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.teal,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // REQUEST HISTORY
          const Text(
            'REQUEST HISTORY',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),

          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _service.getNursingRequests(),
            builder: (context, snapshot) {
              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Center(
                    child: Text(
                      'No home nursing requests submitted yet.',
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                  ),
                );
              }

              return Column(
                children: docs.map((doc) {
                  final data = doc.data();
                  final status =
                      data['status'] ?? 'Pending Provider Confirmation';
                  final isCancelled = status == 'Cancelled';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                data['careRequirement'] ?? 'Nursing Care',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppColors.dark,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isCancelled
                                    ? Colors.red.withValues(alpha: 0.1)
                                    : AppColors.pale,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                status,
                                style: TextStyle(
                                  color: isCancelled
                                      ? AppColors.red
                                      : AppColors.teal,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Patient: ${data['patientName']} â€¢ Phone: ${data['contactNumber']}',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          'Date/Time: ${data['preferredDate']} at ${data['preferredTime']}',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                        if (!isCancelled) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => _cancelRequest(doc.id),
                              child: const Text(
                                'Cancel Request',
                                style: TextStyle(
                                  color: AppColors.red,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF526663),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: AppColors.muted, size: 20),
      filled: true,
      fillColor: AppColors.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    );
  }
}

// ============================================================
// 3. MEDICINE REMINDERS SYSTEM TAB
// ============================================================

class _MedicineRemindersTab extends StatefulWidget {
  const _MedicineRemindersTab();

  @override
  State<_MedicineRemindersTab> createState() => _MedicineRemindersTabState();
}

class _MedicineRemindersTabState extends State<_MedicineRemindersTab> {
  User? get _user => FirebaseAuth.instance.currentUser;

  CollectionReference<Map<String, dynamic>> get _collection => FirebaseFirestore
      .instance
      .collection('users')
      .doc(_user!.uid)
      .collection('medicines');

  int _notificationId(String documentId) {
    var hash = 0;
    for (final unit in documentId.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  Future<void> _addOrEditMedicine({
    String? docId,
    Map<String, dynamic>? oldData,
  }) async {
    final nameCtrl = TextEditingController(
      text: oldData?['name']?.toString() ?? '',
    );
    final instructionsCtrl = TextEditingController(
      text: oldData?['instructions']?.toString() ?? '',
    );

    TimeOfDay selectedTime = TimeOfDay(
      hour: (oldData?['reminderHour'] as num?)?.toInt() ?? 8,
      minute: (oldData?['reminderMinute'] as num?)?.toInt() ?? 0,
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            docId == null ? 'Add Medicine Record' : 'Edit Medicine Record',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Medicine Name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: instructionsCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Prescribed Instructions',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  elevation: 0,
                  color: AppColors.pale,
                  child: ListTile(
                    leading: const Icon(
                      Icons.alarm_rounded,
                      color: AppColors.teal,
                    ),
                    title: const Text('Reminder Time'),
                    subtitle: Text(selectedTime.format(dialogContext)),
                    trailing: const Icon(Icons.access_time_rounded),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: dialogContext,
                        initialTime: selectedTime,
                      );
                      if (picked != null) {
                        setDialogState(() => selectedTime = picked);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.teal),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save Record'),
            ),
          ],
        ),
      ),
    );

    final name = nameCtrl.text.trim();
    final instructions = instructionsCtrl.text.trim();
    nameCtrl.dispose();
    instructionsCtrl.dispose();

    if (result != true || !mounted) return;

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter medicine name.')),
      );
      return;
    }

    try {
      final allowed = await NotificationService.requestPermission();
      if (!mounted) return;

      if (docId != null) {
        await NotificationService.cancelReminder(_notificationId(docId));
      }

      final payload = <String, dynamic>{
        'name': name,
        'instructions': instructions,
        'reminderHour': selectedTime.hour,
        'reminderMinute': selectedTime.minute,
        'reminderTimeStr': selectedTime.format(context),
        'reminderEnabled': false,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      late String savedId;

      if (docId == null) {
        payload['createdAt'] = FieldValue.serverTimestamp();
        final ref = await _collection.add(payload);
        savedId = ref.id;
      } else {
        await _collection.doc(docId).update(payload);
        savedId = docId;
      }

      bool scheduled = false;

      if (allowed) {
        scheduled = await NotificationService.scheduleDailyReminder(
          id: _notificationId(savedId),
          medicineName: name,
          instructions: instructions,
          hour: selectedTime.hour,
          minute: selectedTime.minute,
        );

        if (scheduled) {
          await _collection.doc(savedId).update({'reminderEnabled': true});
        }
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            scheduled
                ? 'Medicine saved and reminder scheduled.'
                : 'Medicine saved. Reminder is currently off.',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not save medicine: $e')));
      }
    }
  }

  Future<void> _toggleReminder(String docId, Map<String, dynamic> data) async {
    final currentEnabled = data['reminderEnabled'] == true;

    try {
      if (!currentEnabled) {
        final allowed = await NotificationService.requestPermission();

        if (!mounted) return;

        if (!allowed) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Notification permission denied.')),
          );
          return;
        }

        final scheduled = await NotificationService.scheduleDailyReminder(
          id: _notificationId(docId),
          medicineName: data['name']?.toString() ?? 'Medicine',
          instructions: data['instructions']?.toString() ?? '',
          hour: (data['reminderHour'] as num?)?.toInt() ?? 8,
          minute: (data['reminderMinute'] as num?)?.toInt() ?? 0,
        );

        if (!scheduled) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Could not schedule this reminder. Please try again.',
                ),
              ),
            );
          }
          return;
        }

        await _collection.doc(docId).update({'reminderEnabled': true});

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Daily reminder enabled.')),
          );
        }
      } else {
        await NotificationService.cancelReminder(_notificationId(docId));

        await _collection.doc(docId).update({'reminderEnabled': false});

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Daily reminder turned off.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Reminder update failed: $e')));
      }
    }
  }

  Future<void> _deleteMedicine(String docId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Medicine Record?'),
        content: const Text(
          'This will delete this medicine record and cancel its reminder. '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await NotificationService.cancelReminder(_notificationId(docId));
      await _collection.doc(docId).delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Medicine record deleted successfully.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete medicine: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null) {
      return const Center(
        child: Text('Please log in to view medicine reminders.'),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _collection.snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];

        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 40),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'YOUR MEDICINE SCHEDULE',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _addOrEditMedicine(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Medicine'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.teal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (docs.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.medication_outlined,
                      size: 48,
                      color: AppColors.muted,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No Medicine Reminders',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.dark,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Add your prescribed medicines and instructions to receive daily notifications.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                  ],
                ),
              )
            else
              ...docs.map((doc) {
                final data = doc.data();
                final enabled = data['reminderEnabled'] == true;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0A000000),
                        blurRadius: 14,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: enabled
                              ? AppColors.pale
                              : Colors.grey.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.medication_rounded,
                          color: enabled ? AppColors.teal : Colors.grey,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data['name'] ?? 'Medicine',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: AppColors.dark,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              data['instructions'] ?? 'No instructions',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Daily at ${data['reminderTimeStr'] ?? ''}',
                              style: const TextStyle(
                                color: AppColors.teal,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: enabled,
                        activeColor: AppColors.teal,
                        onChanged: (_) => _toggleReminder(doc.id, data),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (val) {
                          if (val == 'edit')
                            _addOrEditMedicine(docId: doc.id, oldData: data);
                          if (val == 'delete') _deleteMedicine(doc.id);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              'Delete',
                              style: TextStyle(color: AppColors.red),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

// ============================================================
// 4. EMERGENCY RESCUE TAB
// ============================================================

class _EmergencyRescueTab extends StatelessWidget {
  const _EmergencyRescueTab();

  Future<void> _call1122() async {
    final uri = Uri(scheme: 'tel', path: '1122');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3F2),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFF2D6D3)),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.emergency_rounded,
                  color: AppColors.red,
                  size: 56,
                ),
                const SizedBox(height: 16),
                const Text(
                  'EMERGENCY AMBULANCE',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Rescue 1122',
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    color: AppColors.red,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'For critical health emergencies, tap below to contact Rescue 1122 directly. Do not wait for online requests.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _call1122,
                    icon: const Icon(Icons.call_rounded),
                    label: const Text(
                      'Call Rescue 1122 Now',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
