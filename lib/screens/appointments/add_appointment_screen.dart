
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/appointment_model.dart';
import '../../core/models/doctor_profile_model.dart';
import '../../core/models/treatment_model.dart';
import '../../core/services/appointment_service.dart';
import '../../core/services/doctor_service.dart';

import '../../providers/appointment_provider.dart';
import '../../providers/clinic_provider.dart';
import '../../providers/doctor_provider.dart';
import '../../providers/treatment_provider.dart';

// ===============================================================
// ADD APPOINTMENT SCREEN
// ===============================================================

class AddAppointmentScreen extends StatefulWidget {
  const AddAppointmentScreen({super.key});

  @override
  State<AddAppointmentScreen> createState() =>
      _AddAppointmentScreenState();
}

class _AddAppointmentScreenState extends State<AddAppointmentScreen> {
  final _reasonController = TextEditingController();
  final _notesController = TextEditingController();
  final _patientSearchController = TextEditingController();

  PatientSearchResult? _selectedPatient;
  TreatmentModel? _selectedTreatment;
  DoctorDirectoryEntry? _selectedDoctor;
  AppointmentSlot? _selectedSlot;

  DateTime _selectedDate = DateTime.now();

  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_initialized) return;
    _initialized = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final clinic = context.read<ClinicProvider>();
      final clinicId = clinic.clinicId;

      if (clinicId == null || clinicId.isEmpty) return;

      context.read<DoctorProvider>().initialize(clinicId);
      context.read<TreatmentProvider>().initialize(clinicId);
    });
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _notesController.dispose();
    _patientSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clinic = context.watch<ClinicProvider>();
    final appointments = context.watch<AppointmentProvider>();
    final doctors = context.watch<DoctorProvider>();
    final treatments = context.watch<TreatmentProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: Color(0xFF252842),
          ),
        ),
        title: const Text(
          'New appointment',
          style: TextStyle(
            color: Color(0xFF252842),
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 850;

            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? 35 : 18,
                vertical: 22,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 1000,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildIntro(),

                      const SizedBox(height: 24),

                      _buildSection(
                        number: '01',
                        title: 'Patient details',
                        subtitle:
                            'Search an existing patient or register a new one.',
                        child: _buildPatientSection(appointments),
                      ),

                      const SizedBox(height: 18),

                      _buildSection(
                        number: '02',
                        title: 'Treatment',
                        subtitle:
                            'Choose the service the patient needs.',
                        child: _buildTreatmentSection(treatments),
                      ),

                      const SizedBox(height: 18),

                      _buildSection(
                        number: '03',
                        title: 'Doctor',
                        subtitle:
                            'Choose a doctor assigned to this treatment and branch.',
                        child: _buildDoctorSection(
                          doctors,
                          clinic.branchId,
                        ),
                      ),

                      const SizedBox(height: 18),

                      _buildSection(
                        number: '04',
                        title: 'Date and time',
                        subtitle:
                            'Select an available appointment slot.',
                        child: _buildAvailabilitySection(
                          appointments,
                          clinic.branchId,
                        ),
                      ),

                      const SizedBox(height: 18),

                      _buildSection(
                        number: '05',
                        title: 'Additional information',
                        subtitle:
                            'Add a reason or notes if required.',
                        child: _buildAdditionalInformation(),
                      ),

                      const SizedBox(height: 20),

                      _buildBookingSummary(),

                      const SizedBox(height: 22),

                      _buildConfirmButton(
                        appointments,
                        clinic.branchId,
                      ),

                      const SizedBox(height: 25),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // =============================================================
  // INTRO
  // =============================================================

  Widget _buildIntro() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(23),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF5558D9),
            Color(0xFF8580E9),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create a new booking',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 7),
                Text(
                  'Complete the steps below to schedule '
                  'a patient appointment.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 15),
          Icon(
            Icons.event_available_rounded,
            color: Colors.white,
            size: 45,
          ),
        ],
      ),
    );
  }

  // =============================================================
  // SECTION CONTAINER
  // =============================================================

  Widget _buildSection({
    required String number,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFECEEF4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFECEBFF),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Center(
                  child: Text(
                    number,
                    style: const TextStyle(
                      color: Color(0xFF5558D9),
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF252842),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          Padding(
            padding: const EdgeInsets.only(left: 45),
            child: Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF9296A9),
              ),
            ),
          ),

          const SizedBox(height: 20),

          child,
        ],
      ),
    );
  }

  // =============================================================
  // PATIENT SECTION
  // =============================================================

  Widget _buildPatientSection(
    AppointmentProvider provider,
  ) {
    if (_selectedPatient != null) {
      return _selectedPatientCard();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _patientSearchController,
          keyboardType: TextInputType.text,
          onChanged: provider.searchPatients,
          decoration: InputDecoration(
            hintText: 'Search by patient name or phone number...',
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: Color(0xFF7779D9),
            ),
            suffixIcon: provider.isSearchingPatients
                ? const Padding(
                    padding: EdgeInsets.all(13),
                    child: SizedBox(
                      height: 17,
                      width: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    ),
                  )
                : null,
            filled: true,
            fillColor: const Color(0xFFF8F8FC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: BorderSide.none,
            ),
          ),
        ),

        if (provider.patientResults.isNotEmpty) ...[
          const SizedBox(height: 12),

          ...provider.patientResults.map(
            (patient) => ListTile(
              onTap: () {
                setState(() {
                  _selectedPatient = patient;
                  _patientSearchController.clear();
                });
                provider.clearPatientSearch();
              },
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFECEBFF),
                child: Icon(
                  Icons.person_rounded,
                  color: Color(0xFF5558D9),
                ),
              ),
              title: Text(
                patient.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              subtitle: Text(
                patient.phone,
                style: const TextStyle(fontSize: 11),
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
              ),
            ),
          ),
        ],

        const SizedBox(height: 14),

        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _showAddPatientDialog(
              initialPhone: _looksLikePhone(_patientSearchController.text)
                  ? _patientSearchController.text.trim()
                  : '',
            ),
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: const Text('Add new patient'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF5558D9),
              side: const BorderSide(
                color: Color(0xFFDADAF7),
              ),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _selectedPatientCard() {
    final patient = _selectedPatient!;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF8F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFCDEFE0),
        ),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Color(0xFFD4F2E5),
            child: Icon(
              Icons.person_rounded,
              color: Color(0xFF179C78),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  patient.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF235C49),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  patient.phone,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF638A7D),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _selectedPatient = null;
              });
            },
            icon: const Icon(
              Icons.close_rounded,
              color: Color(0xFF638A7D),
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // ADD PATIENT DIALOG
  // =============================================================

  bool _looksLikePhone(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    return digits.length >= 7 && digits.length <= 15;
  }

  Future<void> _showAddPatientDialog({String initialPhone = ''}) async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController(text: initialPhone);
    final emailController = TextEditingController();

    final formKey = GlobalKey<FormState>();

    final result = await showDialog<PatientSearchResult>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final provider = context.watch<AppointmentProvider>();

            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                'Register patient',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              content: Form(
                key: formKey,
                child: SizedBox(
                  width: 380,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _dialogField(
                          controller: nameController,
                          label: 'Patient name',
                          icon: Icons.person_outline,
                          validator: (value) {
                            if (value == null ||
                                value.trim().isEmpty) {
                              return 'Enter patient name';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 13),
                        _dialogField(
                          controller: phoneController,
                          label: 'Phone number',
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          validator: (value) {
                            if (value == null ||
                                value.trim().isEmpty) {
                              return 'Enter phone number';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 13),
                        _dialogField(
                          controller: emailController,
                          label: 'Email (optional)',
                          icon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        if (provider.errorMessage != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            provider.errorMessage!,
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: provider.isCreatingPatient
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: provider.isCreatingPatient
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) {
                            return;
                          }

                          final patient =
                              await provider.createPatient(
                            name: nameController.text.trim(),
                            phone: phoneController.text.trim(),
                            email: emailController.text.trim(),
                          );

                          if (patient != null &&
                              dialogContext.mounted) {
                            Navigator.pop(dialogContext, patient);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5558D9),
                    foregroundColor: Colors.white,
                  ),
                  child: provider.isCreatingPatient
                      ? const SizedBox(
                          height: 17,
                          width: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save patient'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();

    if (result != null && mounted) {
      setState(() {
        _selectedPatient = result;
      });
    }
  }

  Widget _dialogField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: const Color(0xFFF7F7FB),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  // =============================================================
  // TREATMENT SECTION
  // =============================================================

  Widget _buildTreatmentSection(
    TreatmentProvider provider,
  ) {
    final availableTreatments = provider.activeTreatments;

    if (availableTreatments.isEmpty) {
      return const _Notice(
        message:
            'No active treatments found. Add a treatment before creating a booking.',
      );
    }

    return Column(
      children: availableTreatments.map((treatment) {
        final selected = _selectedTreatment?.id == treatment.id;

        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedTreatment = treatment;
              _selectedDoctor = null;
              _selectedSlot = null;
            });
            context.read<AppointmentProvider>().clearAvailableSlots();
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFFF0F0FF)
                  : const Color(0xFFF9F9FC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected
                    ? const Color(0xFF7779D9)
                    : const Color(0xFFEDEEF4),
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: const Color(0xFF5558D9),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        treatment.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${treatment.durationMinutes} minutes',
                        style: const TextStyle(
                          color: Color(0xFF9296A9),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '₹${treatment.basePrice.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF5558D9),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // =============================================================
  // DOCTOR SECTION
  // =============================================================

  Widget _buildDoctorSection(
    DoctorProvider provider,
    String? branchId,
  ) {
    if (_selectedTreatment == null) {
      return const _Notice(
        message: 'Select a treatment first.',
      );
    }

    if (branchId == null || branchId.isEmpty) {
      return const _Notice(
        message: 'Select a clinic branch before booking.',
      );
    }

    final eligibleDoctors = provider.doctors.where((doctor) {
      final profile = doctor.profile;

      if (profile == null || !doctor.isActive) return false;

      final branchAssigned = profile.branchIds.isEmpty ||
          profile.branchIds.contains(branchId);

      final treatmentAssigned = profile.treatmentIds.isEmpty ||
          profile.treatmentIds.contains(_selectedTreatment!.id);

      return branchAssigned && treatmentAssigned;
    }).toList();

    if (eligibleDoctors.isEmpty) {
      return const _Notice(
        message:
            'No active doctor is assigned to this treatment and branch.',
      );
    }

    return Column(
      children: eligibleDoctors.map((doctor) {
        final selected = _selectedDoctor?.userId == doctor.userId;

        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedDoctor = doctor;
              _selectedSlot = null;
            });
            context.read<AppointmentProvider>().clearAvailableSlots();
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFFF0F0FF)
                  : const Color(0xFFF9F9FC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected
                    ? const Color(0xFF7779D9)
                    : const Color(0xFFEDEEF4),
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 23,
                  backgroundColor: const Color(0xFFECEBFF),
                  backgroundImage: doctor.photoUrl != null &&
                          doctor.photoUrl!.isNotEmpty
                      ? NetworkImage(doctor.photoUrl!)
                      : null,
                  child: doctor.photoUrl == null ||
                          doctor.photoUrl!.isEmpty
                      ? const Icon(
                          Icons.person_rounded,
                          color: Color(0xFF5558D9),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doctor.name,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        doctor.specialization,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF9296A9),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: const Color(0xFF5558D9),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // =============================================================
  // AVAILABILITY SECTION
  // =============================================================

  Widget _buildAvailabilitySection(
    AppointmentProvider provider,
    String? branchId,
  ) {
    if (_selectedDoctor == null || _selectedTreatment == null) {
      return const _Notice(
        message: 'Select a treatment and doctor first.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: _pickAppointmentDate,
          borderRadius: BorderRadius.circular(13),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F7FC),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: const Color(0xFFEDEEF4),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_month_rounded,
                  color: Color(0xFF5558D9),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    _formatDate(_selectedDate),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: Color(0xFF85899E),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: provider.isLoadingSlots
                ? null
                : () async {
                    if (branchId == null || branchId.isEmpty) {
                      return;
                    }

                    setState(() {
                      _selectedSlot = null;
                    });

                    await provider.loadAvailableSlots(
                      doctorId: _selectedDoctor!.userId,
                      branchId: branchId,
                      treatmentId: _selectedTreatment!.id,
                      date: _selectedDate,
                    );
                  },
            icon: const Icon(Icons.search_rounded),
            label: Text(
              provider.isLoadingSlots
                  ? 'Checking availability...'
                  : 'Check available slots',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5558D9),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),

        if (provider.errorMessage != null &&
            !provider.isLoadingSlots) ...[
          const SizedBox(height: 12),
          Text(
            provider.errorMessage!,
            style: const TextStyle(
              color: Colors.red,
              fontSize: 12,
            ),
          ),
        ],

        if (provider.availableSlots.isNotEmpty) ...[
          const SizedBox(height: 18),

          const Text(
            'Available time slots',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Color(0xFF252842),
            ),
          ),

          const SizedBox(height: 12),

          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: provider.availableSlots.map((slot) {
              final selected =
                  _selectedSlot?.startAt == slot.startAt;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedSlot = slot;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFF5558D9)
                        : const Color(0xFFF7F7FC),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: selected
                          ? const Color(0xFF5558D9)
                          : const Color(0xFFE6E7F0),
                    ),
                  ),
                  child: Text(
                    _formatTime(slot.startAt),
                    style: TextStyle(
                      color: selected
                          ? Colors.white
                          : const Color(0xFF444761),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ] else if (!provider.isLoadingSlots) ...[
          const SizedBox(height: 12),
          const Text(
            'Choose a date and check availability to see time slots.',
            style: TextStyle(
              fontSize: 11,
              color: Color(0xFF9296A9),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _pickAppointmentDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(DateTime.now())
          ? DateTime.now()
          : _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(
        const Duration(days: 180),
      ),
    );

    if (date == null || !mounted) return;

    setState(() {
      _selectedDate = date;
      _selectedSlot = null;
    });

    context.read<AppointmentProvider>().clearAvailableSlots();
  }

  // =============================================================
  // ADDITIONAL INFORMATION
  // =============================================================

  Widget _buildAdditionalInformation() {
    return Column(
      children: [
        TextField(
          controller: _reasonController,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: 'Reason for appointment',
            hintText: 'Enter reason or symptoms...',
            filled: true,
            fillColor: const Color(0xFFF8F8FC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 13),
        TextField(
          controller: _notesController,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: 'Additional notes',
            hintText: 'Optional instructions...',
            filled: true,
            fillColor: const Color(0xFFF8F8FC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  // =============================================================
  // BOOKING SUMMARY
  // =============================================================

  Widget _buildBookingSummary() {
    if (_selectedTreatment == null) {
      return const SizedBox.shrink();
    }

    final price = _selectedSlot?.price ??
        (_selectedDoctor?.profile?.consultationFee ??
            _selectedTreatment!.basePrice);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFECEBFF),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Booking summary',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: Color(0xFF34365E),
            ),
          ),

          const SizedBox(height: 14),

          _summaryRow(
            'Patient',
            _selectedPatient?.name ?? 'Not selected',
          ),

          _summaryRow(
            'Treatment',
            _selectedTreatment!.name,
          ),

          _summaryRow(
            'Doctor',
            _selectedDoctor?.name ?? 'Not selected',
          ),

          _summaryRow(
            'Date',
            _formatDate(_selectedDate),
          ),

          _summaryRow(
            'Time',
            _selectedSlot == null
                ? 'Not selected'
                : _formatTime(_selectedSlot!.startAt),
          ),

          const Divider(
            height: 24,
            color: Color(0xFFD7D7F3),
          ),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Appointment fee',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF55577B),
                ),
              ),
              Text(
                '₹${price.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF5558D9),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 85,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF77799A),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF34365E),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // CONFIRM BOOKING
  // =============================================================

  Widget _buildConfirmButton(
    AppointmentProvider provider,
    String? branchId,
  ) {
    final canBook = _selectedPatient != null &&
        _selectedTreatment != null &&
        _selectedDoctor != null &&
        _selectedSlot != null &&
        branchId != null &&
        branchId.isNotEmpty;

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: !canBook || provider.isSaving
            ? null
            : () => _confirmBooking(provider, branchId!),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF5558D9),
          disabledBackgroundColor: const Color(0xFFBFC0D8),
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 17),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: provider.isSaving
            ? const SizedBox(
                width: 21,
                height: 21,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline_rounded),
                  SizedBox(width: 9),
                  Text(
                    'Confirm appointment',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _confirmBooking(
    AppointmentProvider provider,
    String branchId,
  ) async {
    if (_selectedPatient == null ||
        _selectedTreatment == null ||
        _selectedDoctor == null ||
        _selectedSlot == null) {
      return;
    }

    final appointmentId = await provider.createAppointment(
      branchId: branchId,
      patientId: _selectedPatient!.id,
      doctorId: _selectedDoctor!.userId,
      treatmentId: _selectedTreatment!.id,
      startAt: _selectedSlot!.startAt,
      reason: _reasonController.text.trim(),
      notes: _notesController.text.trim(),
    );

    if (!mounted) return;

    if (appointmentId != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Appointment booked successfully.'),
          backgroundColor: Color(0xFF179C78),
        ),
      );

      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ??
                'Unable to create appointment.',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  // =============================================================
  // HELPERS
  // =============================================================

  String _formatDate(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }
}

// ===============================================================
// NOTICE
// ===============================================================

class _Notice extends StatelessWidget {
  final String message;

  const _Notice({
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6E8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: Color(0xFFD88C24),
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF8C682E),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
