import 'package:flutter/material.dart';
import 'package:hospital_service_app/views/profile_screen.dart';
import 'package:provider/provider.dart';
import '../../services/auth_provider.dart' as ap;
import '../../services/firestore_service.dart';
import '../../models/appointment_model.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'appointments_screen.dart';
import 'chat_list_screen.dart';
import 'doctor_schedule_screen.dart';

class DoctorHomeScreen extends StatefulWidget {
  const DoctorHomeScreen({super.key});

  @override
  State<DoctorHomeScreen> createState() => _DoctorHomeScreenState();
}


class _DoctorHomeScreenState extends State<DoctorHomeScreen> {
  int _currentIndex = 0;
  final FirestoreService _firestoreService = FirestoreService();
  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning! 🌅';
    if (hour < 17) return 'Good Afternoon! ☀️';
    return 'Good Evening! 🌙';
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<ap.AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildHomeTab(authProvider),
          const AppointmentsScreen(isDoctor: true),
          const ChatListScreen(),
          const DoctorScheduleScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: HospitalBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        activeColor: AppColors.doctorPrimary,
        items: [
          HospitalNavItem(
            icon: Icons.dashboard_outlined,
            selectedIcon: Icons.dashboard_rounded,
            label: 'Dashboard',
          ),
          HospitalNavItem(
            icon: Icons.calendar_month_outlined,
            selectedIcon: Icons.calendar_month,
            label: 'Appointments',
          ),
          HospitalNavItem(
            icon: Icons.chat_bubble_outline,
            selectedIcon: Icons.chat_bubble,
            label: 'Messages',
          ),
          HospitalNavItem(
            icon: Icons.schedule_outlined,
            selectedIcon: Icons.schedule,
            label: 'Schedule',
          ),
          HospitalNavItem(
            icon: Icons.person_outline,
            selectedIcon: Icons.person,
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab(ap.AuthProvider authProvider) {
    final doctor = authProvider.doctorProfile;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            decoration:
            const BoxDecoration(gradient: AppColors.doctorGradient),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _getGreeting(),
                                style: TextStyle(
                                    color: Colors.white.withOpacity(0.85),
                                    fontSize: 14),
                              ),
                              Text(
                                'Dr. ${authProvider.displayName}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (doctor != null)
                                Text(
                                  doctor.specialization,
                                  style: TextStyle(
                                      color: Colors.white.withOpacity(0.8),
                                      fontSize: 13),
                                ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => setState(() => _currentIndex = 4),
                          child: CircleAvatar(
                            radius: 28,
                            backgroundColor:
                            Colors.white.withOpacity(0.2),
                            backgroundImage: authProvider.photoUrl != null
                                ? NetworkImage(authProvider.photoUrl!)
                                : null,
                            child: authProvider.photoUrl == null
                                ? Text(
                              authProvider.displayName.isNotEmpty
                                  ? authProvider.displayName[0]
                                  .toUpperCase()
                                  : 'D',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 20,
                              ),
                            )
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Toggle availability
                    if (doctor != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              doctor.isAvailable
                                  ? Icons.check_circle
                                  : Icons.cancel,
                              color: doctor.isAvailable
                                  ? Colors.greenAccent
                                  : Colors.redAccent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                doctor.isAvailable
                                    ? 'You are available for appointments'
                                    : 'You are currently unavailable',
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 13),
                              ),
                            ),
                            Switch(
                              value: doctor.isAvailable,
                              onChanged: (v) async {
                                await _firestoreService
                                    .updateDoctorAvailability(
                                    doctor.uid, v);
                                await authProvider.updateDoctorProfile(
                                    doctor.copyWith(isAvailable: v));
                              },
                              activeColor: Colors.greenAccent,
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Today's Overview
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Today's Overview",
                    style: AppTextStyles.heading3),
                const SizedBox(height: 12),
                StreamBuilder<List<AppointmentModel>>(
                  stream: authProvider.user != null
                      ? _firestoreService
                      .getDoctorAppointments(authProvider.user!.uid)
                      : const Stream.empty(),
                  builder: (context, snapshot) {
                    final appointments = snapshot.data ?? [];
                    final today = DateTime.now();
                    final todayAppts = appointments.where((a) {
                      return a.appointmentDate.day == today.day &&
                          a.appointmentDate.month == today.month &&
                          a.appointmentDate.year == today.year;
                    }).toList();

                    final pending = appointments
                        .where(
                            (a) => a.status == AppConstants.statusPending)
                        .length;
                    final confirmed = appointments
                        .where((a) =>
                    a.status == AppConstants.statusConfirmed)
                        .length;
                    final completed = appointments
                        .where((a) =>
                    a.status == AppConstants.statusCompleted)
                        .length;

                    return Column(
                      children: [
                        Row(
                          children: [
                            _OverviewCard(
                              label: "Today's Patients",
                              value: '${todayAppts.length}',
                              icon: Icons.people,
                              color: AppColors.doctorPrimary,
                            ),
                            const SizedBox(width: 12),
                            _OverviewCard(
                              label: 'Pending',
                              value: '$pending',
                              icon: Icons.schedule,
                              color: AppColors.warning,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _OverviewCard(
                              label: 'Confirmed',
                              value: '$confirmed',
                              icon: Icons.check_circle_outline,
                              color: AppColors.success,
                            ),
                            const SizedBox(width: 12),
                            _OverviewCard(
                              label: 'Completed',
                              value: '$completed',
                              icon: Icons.task_alt,
                              color: AppColors.accent,
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Upcoming Appointments',
                        style: AppTextStyles.heading3),
                    GestureDetector(
                      onTap: () => setState(() => _currentIndex = 1),
                      child: const Text(
                        'View All',
                        style: TextStyle(
                          color: AppColors.doctorPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),

        StreamBuilder<List<AppointmentModel>>(
          stream: authProvider.user != null
              ? _firestoreService
              .getDoctorAppointments(authProvider.user!.uid)
              : const Stream.empty(),
          builder: (context, snapshot) {
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      children: [
                        Icon(Icons.calendar_month,
                            size: 60,
                            color: AppColors.textLight.withOpacity(0.5)),
                        const SizedBox(height: 12),
                        const Text('No appointments yet',
                            style: AppTextStyles.body),
                      ],
                    ),
                  ),
                ),
              );
            }

            final upcoming = snapshot.data!
                .where((a) =>
            a.appointmentDate.isAfter(DateTime.now()) &&
                a.status != AppConstants.statusCancelled)
                .take(5)
                .toList();

            return SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                      (ctx, i) => AppointmentCard(
                    appointment: upcoming[i],
                    isDoctor: true,
                    onStatusUpdate: () =>
                        _showStatusUpdateDialog(upcoming[i]),
                  ),
                  childCount: upcoming.length,
                ),
              ),
            );
          },
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 20)),
      ],
    );
  }

  void _showStatusUpdateDialog(AppointmentModel appointment) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Update Appointment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Patient: ${appointment.patientName}',
              style: AppTextStyles.bodyBold,
            ),
            const SizedBox(height: 8),
            Text(
              '${appointment.timeSlot} on ${_formatDate(appointment.appointmentDate)}',
              style: AppTextStyles.body,
            ),
            const SizedBox(height: 16),
            const Text('Select new status:',
                style: AppTextStyles.bodyBold),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          if (appointment.status == AppConstants.statusPending) ...[
            OutlinedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await _firestoreService.updateAppointmentStatus(
                    appointment.id, AppConstants.statusCancelled);
              },
              style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error),
              child: const Text('Decline'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await _firestoreService.updateAppointmentStatus(
                    appointment.id, AppConstants.statusConfirmed);
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success),
              child: const Text('Confirm'),
            ),
          ],
          if (appointment.status == AppConstants.statusConfirmed)
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await _firestoreService.updateAppointmentStatus(
                    appointment.id, AppConstants.statusCompleted);
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary),
              child: const Text('Mark Complete'),
            ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${date.day} ${months[date.month - 1]}, ${date.year}';
  }
}

class _OverviewCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _OverviewCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  Text(label,
                      style: AppTextStyles.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}