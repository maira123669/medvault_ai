import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/appointment_service.dart';

class AddAppointmentScreen extends StatefulWidget {
  final Map<String, dynamic>? initialData;
  final String? appointmentId;

  const AddAppointmentScreen({super.key, this.initialData, this.appointmentId});

  @override
  State<AddAppointmentScreen> createState() => _AddAppointmentScreenState();
}

class _AddAppointmentScreenState extends State<AddAppointmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final AppointmentService _appointmentService = AppointmentService();

  final TextEditingController _doctorController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  final List<String> _specialties = [
    'General Physician',
    'Cardiologist',
    'Dermatologist',
    'Dentist',
    'Neurologist',
    'Pediatrician',
    'Orthopedic',
    'Eye Specialist',
    'Gynecologist',
    'Other',
  ];

  String _specialty = 'General Physician';

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));

  TimeOfDay _selectedTime = const TimeOfDay(hour: 10, minute: 0);

  bool _isSaving = false;

  bool get _isEditing => widget.initialData != null;

  @override
  void initState() {
    super.initState();

    final data = widget.initialData;

    if (data == null) return;

    _doctorController.text = (data['doctorName'] ?? '').toString();

    _locationController.text = (data['location'] ?? '').toString();

    _notesController.text = (data['notes'] ?? '').toString();

    final specialty = (data['specialty'] ?? '').toString();

    if (_specialties.contains(specialty)) {
      _specialty = specialty;
    } else if (specialty.isNotEmpty) {
      _specialty = 'Other';
    }

    final rawDate = data['appointmentDateTime'] ?? data['dateTime'];

    DateTime? dateTime;

    if (rawDate is Timestamp) {
      dateTime = rawDate.toDate();
    } else if (rawDate is DateTime) {
      dateTime = rawDate;
    } else if (rawDate is String) {
      dateTime = DateTime.tryParse(rawDate);
    }

    if (dateTime != null) {
      _selectedDate = dateTime;
      _selectedTime = TimeOfDay.fromDateTime(dateTime);
    }
  }

  @override
  void dispose() {
    _doctorController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        backgroundColor: error ? AppColors.red : AppColors.dark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(now) ? now : _selectedDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.teal,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.dark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.teal,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.dark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  DateTime get _appointmentDateTime {
    return DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
  }

  Future<void> _saveAppointment() async {
    if (_isSaving) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_appointmentDateTime.isBefore(DateTime.now())) {
      _showMessage('Please choose a future appointment time.', error: true);
      return;
    }

    setState(() => _isSaving = true);

    try {
      final doctorName = _doctorController.text.trim();
      final location = _locationController.text.trim();
      final notes = _notesController.text.trim();
      final dateTime = _appointmentDateTime;

      if (_isEditing) {
        final id =
            widget.appointmentId ??
            widget.initialData?['appointmentId']?.toString() ??
            widget.initialData?['id']?.toString();

        if (id == null || id.isEmpty) {
          throw Exception('Appointment ID is missing.');
        }

        await _appointmentService.updateAppointment(
          appointmentId: id,
          doctorName: doctorName,
          specialty: _specialty,
          location: location,
          appointmentDateTime: dateTime,
          notes: notes,
          status: (widget.initialData?['status'] ?? 'Upcoming').toString(),
        );
      } else {
        await _appointmentService.addAppointment(
          doctorName: doctorName,
          specialty: _specialty,
          location: location,
          appointmentDateTime: dateTime,
          notes: notes,
        );
      }

      if (!mounted) return;

      _showMessage(
        _isEditing
            ? 'Appointment updated successfully.'
            : 'Appointment added successfully.',
      );

      Navigator.pop(context, true);
    } catch (e) {
      _showMessage(
        'Could not save appointment. Please try again.',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: const IconThemeData(color: AppColors.dark),
        title: Text(
          _isEditing ? 'Edit Appointment' : 'New Appointment',
          style: const TextStyle(
            color: AppColors.dark,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              _buildIntro(),
              const SizedBox(height: 24),
              _sectionTitle('DOCTOR INFORMATION'),
              const SizedBox(height: 12),
              _buildDoctorFields(),
              const SizedBox(height: 24),
              _sectionTitle('APPOINTMENT SCHEDULE'),
              const SizedBox(height: 12),
              _buildScheduleCard(),
              const SizedBox(height: 24),
              _sectionTitle('ADDITIONAL NOTES'),
              const SizedBox(height: 12),
              _buildNotesField(),
              const SizedBox(height: 30),
              _buildSaveButton(),
              const SizedBox(height: 14),
              const Center(
                child: Text(
                  'Keep your healthcare visits organized.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIntro() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.pale,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        children: [
          Icon(Icons.calendar_month_rounded, color: AppColors.teal, size: 36),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Plan your healthcare visit',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Add doctor details and choose your preferred date and time.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.dark,
        fontSize: 16,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.3,
      ),
    );
  }

  Widget _buildDoctorFields() {
    return _card(
      Column(
        children: [
          _inputField(
            controller: _doctorController,
            label: 'Doctor name',
            hint: 'Enter doctor name',
            icon: Icons.person_outline_rounded,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter doctor name';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _specialty,
            isExpanded: true,
            style: const TextStyle(fontSize: 14, color: AppColors.dark, fontWeight: FontWeight.w600),
            decoration: _decoration(
              'Specialty',
              Icons.medical_services_outlined,
            ),
            items: _specialties.map((specialty) {
              return DropdownMenuItem<String>(
                value: specialty,
                child: Text(specialty),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _specialty = value);
              }
            },
          ),
          const SizedBox(height: 16),
          _inputField(
            controller: _locationController,
            label: 'Clinic / Hospital',
            hint: 'Enter clinic or hospital name',
            icon: Icons.location_on_outlined,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter clinic or hospital';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleCard() {
    return _card(
      Column(
        children: [
          _selectionTile(
            icon: Icons.calendar_today_outlined,
            title: 'Appointment date',
            value: DateFormat('EEEE, dd MMM yyyy').format(_selectedDate),
            onTap: _pickDate,
          ),
          const Divider(height: 22, color: AppColors.border),
          _selectionTile(
            icon: Icons.access_time_rounded,
            title: 'Appointment time',
            value: _selectedTime.format(context),
            onTap: _pickTime,
          ),
        ],
      ),
    );
  }

  Widget _selectionTile({
    required IconData icon,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: AppColors.pale,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.teal, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.dark,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.edit_calendar_outlined,
            color: AppColors.teal,
            size: 21,
          ),
        ],
      ),
    );
  }

  Widget _buildNotesField() {
    return _card(
      TextFormField(
        controller: _notesController,
        maxLines: 4,
        maxLength: 500,
        textCapitalization: TextCapitalization.sentences,
        style: const TextStyle(fontSize: 14, color: AppColors.dark),
        decoration: _decoration('Notes (optional)', Icons.notes_rounded)
            .copyWith(
              hintText: 'Add symptoms, questions or visit reminders...',
              alignLabelWithHint: true,
            ),
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      textCapitalization: TextCapitalization.words,
      style: const TextStyle(fontSize: 14, color: AppColors.dark, fontWeight: FontWeight.w600),
      decoration: _decoration(label, icon).copyWith(hintText: hint),
    );
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontSize: 13, color: AppColors.muted),
      prefixIcon: Icon(icon, color: AppColors.teal, size: 21),
      filled: true,
      fillColor: AppColors.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.teal, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.red),
      ),
    );
  }

  Widget _card(Widget child) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.dark.withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      height: 54,
      child: FilledButton.icon(
        onPressed: _isSaving ? null : _saveAppointment,
        icon: _isSaving
            ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Icon(
                _isEditing ? Icons.save_outlined : Icons.calendar_month_rounded,
                size: 20,
              ),
        label: Text(
          _isSaving
              ? 'Saving...'
              : _isEditing
              ? 'Save Changes'
              : 'Add Appointment',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.teal,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
