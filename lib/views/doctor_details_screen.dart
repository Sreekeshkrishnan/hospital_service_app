import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/doctor_model.dart';
import '../../models/appointment_model.dart';
import '../../services/auth_provider.dart' as ap;
import '../../services/firestore_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'chat_screen.dart';

class DoctorDetailsScreen extends StatefulWidget {
  final DoctorModel doctor;
  const DoctorDetailsScreen({super.key, required this.doctor});

  @override
  State<DoctorDetailsScreen> createState() => _DoctorDetailsScreenState();
}

class _DoctorDetailsScreenState extends State<DoctorDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  String? _selectedSlot;
  final _symptomsController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();
  bool _isBooking = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _symptomsController.dispose();
    super.dispose();
  }

  String _getDayName(DateTime date) {
    const days = [
      'Monday', 'Tuesday', 'Wednesday',
      'Thursday', 'Friday', 'Saturday', 'Sunday'
    ];
    return days[date.weekday - 1];
  }

  List<String> get _availableSlots {
    final dayName = _getDayName(_selectedDate);
    return widget.doctor.availableSlots[dayName] ?? [];
  }

  Future<void> _bookAppointment(ap.AuthProvider authProvider) async {
    debugPrint('=== BOOK APPOINTMENT DEBUG ===');
    debugPrint('user: ${authProvider.user?.uid}');
    debugPrint('role: ${authProvider.role}');
    debugPrint('patientProfile: ${authProvider.patientProfile}');
    debugPrint('isPatient: ${authProvider.isPatient}');
    debugPrint('selectedSlot: $_selectedSlot');
    debugPrint('==============================');
    if (_selectedSlot == null) {
      _showSnackBar('Please select a time slot', AppColors.warning);
      return;
    }

    // 2. Patient profile must be loaded — show clear error if not
    final patient = authProvider.patientProfile;
    if (patient == null) {
      _showSnackBar(
        'Your profile is not loaded. Please log out and log in again.',
        AppColors.error,
      );
      return;
    }

    // 3. Show loading overlay
    setState(() => _isBooking = true);

    try {
      // 4. Check slot availability
      final isAvailable = await _firestoreService.isSlotAvailable(
        widget.doctor.uid,
        _selectedDate,
        _selectedSlot!,
      );

      if (!isAvailable) {
        if (mounted) {
          _showSnackBar(
            'This slot is already booked. Please choose another.',
            AppColors.error,
          );
        }
        return;
      }

      // 5. Build appointment model
      final appointment = AppointmentModel(
        id: '',
        patientId: patient.uid,
        patientName: patient.name,
        patientPhoto: patient.photoUrl,
        doctorId: widget.doctor.uid,
        doctorName: widget.doctor.name,
        doctorPhoto: widget.doctor.photoUrl,
        specialization: widget.doctor.specialization,
        appointmentDate: _selectedDate,
        timeSlot: _selectedSlot!,
        status: AppConstants.statusPending,
        symptoms: _symptomsController.text.trim(),
        fee: widget.doctor.consultationFee,
      );

      // 6. Save to Firestore
      await _firestoreService.bookAppointment(appointment);

      if (mounted) {
        _showSuccessDialog();
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Booking failed: $e', AppColors.error);
      }
    } finally {
      if (mounted) setState(() => _isBooking = false);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle,
                  color: AppColors.success, size: 48),
            ),
            const SizedBox(height: 16),
            const Text('Appointment Booked!', style: AppTextStyles.heading3),
            const SizedBox(height: 8),
            Text(
              'Your appointment with Dr. ${widget.doctor.name} is pending confirmation.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body,
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.patientPrimary),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<ap.AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 280,
                pinned: true,
                backgroundColor: AppColors.patientPrimary,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: const BoxDecoration(
                        gradient: AppColors.patientGradient),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        CircleAvatar(
                          radius: 52,
                          backgroundColor: Colors.white.withOpacity(0.2),
                          backgroundImage: widget.doctor.photoUrl != null
                              ? CachedNetworkImageProvider(
                              widget.doctor.photoUrl!)
                              : null,
                          child: widget.doctor.photoUrl == null
                              ? const Icon(Icons.person,
                              size: 52, color: Colors.white)
                              : null,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Dr. ${widget.doctor.name}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          widget.doctor.specialization,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.85),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _DoctorStat(
                                label: 'Rating',
                                value: '${widget.doctor.rating}★'),
                            _DoctorStat(
                                label: 'Patients',
                                value: '${widget.doctor.totalPatients}+'),
                            _DoctorStat(
                                label: 'Experience',
                                value:
                                '${widget.doctor.yearsExperience} Yrs'),
                            _DoctorStat(
                                label: 'Fee',
                                value:
                                '₹${widget.doctor.consultationFee.toInt()}'),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
                leading: IconButton(
                  icon:
                  const Icon(Icons.arrow_back_ios, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.chat_outlined, color: Colors.white),
                    onPressed: () async {
                      final patient = authProvider.patientProfile;
                      if (patient == null) {
                        _showSnackBar(
                          'Profile not loaded. Please log out and log in again.',
                          AppColors.error,
                        );
                        return;
                      }

                      final conversationId =
                      await _firestoreService.getOrCreateConversation(
                        doctorId: widget.doctor.uid,
                        doctorName: widget.doctor.name,
                        doctorPhoto: widget.doctor.photoUrl,
                        patientId: patient.uid,
                        patientName: patient.name,
                        patientPhoto: patient.photoUrl,
                      );

                      if (mounted) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(
                              conversationId: conversationId,
                              otherUserName: 'Dr. ${widget.doctor.name}',
                              otherUserPhoto: widget.doctor.photoUrl,
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),

              SliverToBoxAdapter(
                child: Column(
                  children: [
                    // Hospital info
                    if (widget.doctor.hospital != null)
                      Container(
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.patientPrimary
                                    .withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.local_hospital,
                                  color: AppColors.patientPrimary, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Hospital / Clinic',
                                      style: AppTextStyles.caption),
                                  Text(widget.doctor.hospital!,
                                      style: AppTextStyles.bodyBold),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: widget.doctor.isAvailable
                                    ? AppColors.success.withOpacity(0.1)
                                    : AppColors.error.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                widget.doctor.isAvailable
                                    ? 'Available'
                                    : 'Busy',
                                style: TextStyle(
                                  color: widget.doctor.isAvailable
                                      ? AppColors.success
                                      : AppColors.error,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // About
                    if (widget.doctor.bio != null)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('About', style: AppTextStyles.heading3),
                            const SizedBox(height: 8),
                            Text(widget.doctor.bio!,
                                style: AppTextStyles.body),
                          ],
                        ),
                      ),

                    const SizedBox(height: 16),

                    // Booking section
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Book Appointment',
                              style: AppTextStyles.heading3),
                          const SizedBox(height: 16),

                          // Date picker
                          SizedBox(
                            height: 80,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: 14,
                              itemBuilder: (ctx, i) {
                                final date = DateTime.now()
                                    .add(Duration(days: i + 1));
                                final isSelected =
                                    _selectedDate.day == date.day &&
                                        _selectedDate.month == date.month;
                                final dayName = _getDayName(date);
                                final isAvailable = widget.doctor.availableDays
                                    .contains(dayName);

                                return GestureDetector(
                                  onTap: isAvailable
                                      ? () => setState(() {
                                    _selectedDate = date;
                                    _selectedSlot = null;
                                  })
                                      : null,
                                  child: Container(
                                    width: 60,
                                    margin: const EdgeInsets.only(right: 8),
                                    decoration: BoxDecoration(
                                      gradient: isSelected
                                          ? AppColors.patientGradient
                                          : null,
                                      color: isSelected
                                          ? null
                                          : isAvailable
                                          ? Colors.white
                                          : Colors.grey.shade100,
                                      borderRadius:
                                      BorderRadius.circular(12),
                                      border: isSelected
                                          ? null
                                          : Border.all(
                                          color:
                                          const Color(0xFFDDE8F8)),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                      MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          dayName.substring(0, 3),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: isSelected
                                                ? Colors.white
                                                .withOpacity(0.85)
                                                : AppColors.textLight,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        Text(
                                          '${date.day}',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                            color: isSelected
                                                ? Colors.white
                                                : isAvailable
                                                ? AppColors.textPrimary
                                                : AppColors.textLight,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Time slots
                          if (_availableSlots.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.info_outline,
                                      color: AppColors.warning),
                                  SizedBox(width: 8),
                                  Text('No slots available on this day'),
                                ],
                              ),
                            )
                          else ...[
                            const Text('Available Slots',
                                style: AppTextStyles.bodyBold),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _availableSlots.map((slot) {
                                final isSelected = _selectedSlot == slot;
                                return GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedSlot = slot),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                    decoration: BoxDecoration(
                                      gradient: isSelected
                                          ? AppColors.patientGradient
                                          : null,
                                      color:
                                      isSelected ? null : Colors.white,
                                      borderRadius:
                                      BorderRadius.circular(10),
                                      border: isSelected
                                          ? null
                                          : Border.all(
                                          color:
                                          const Color(0xFFDDE8F8)),
                                    ),
                                    child: Text(
                                      slot,
                                      style: TextStyle(
                                        color: isSelected
                                            ? Colors.white
                                            : AppColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],

                          const SizedBox(height: 16),

                          // Symptoms
                          CustomTextField(
                            label: 'Describe Symptoms (Optional)',
                            controller: _symptomsController,
                            maxLines: 3,
                            prefixIcon: const Icon(Icons.note_alt_outlined,
                                color: AppColors.textLight),
                          ),

                          const SizedBox(height: 20),

                          // Book button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: (widget.doctor.isAvailable &&
                                  !_isBooking)
                                  ? () => _bookAppointment(authProvider)
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.patientPrimary,
                                disabledBackgroundColor:
                                AppColors.patientPrimary.withOpacity(0.6),
                                padding:
                                const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _isBooking
                                  ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                                  : Row(
                                mainAxisAlignment:
                                MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.calendar_month),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Book Appointment — ₹${widget.doctor.consultationFee.toInt()}',
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Full-screen loading overlay while booking
          if (_isBooking)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}

class _DoctorStat extends StatelessWidget {
  final String label;
  final String value;
  const _DoctorStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}