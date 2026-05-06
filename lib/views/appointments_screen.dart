import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_provider.dart' as ap;
import '../../services/firestore_service.dart';
import '../../models/appointment_model.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'chat_screen.dart';

class AppointmentsScreen extends StatefulWidget {
  final bool isDoctor;
  const AppointmentsScreen({super.key, required this.isDoctor});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FirestoreService _firestoreService = FirestoreService();

  final List<String> _tabs = ['Upcoming', 'Pending', 'Completed', 'Cancelled'];

  Color get _roleColor =>
      widget.isDoctor ? AppColors.doctorPrimary : AppColors.patientPrimary;
  LinearGradient get _roleGradient =>
      widget.isDoctor ? AppColors.doctorGradient : AppColors.patientGradient;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<AppointmentModel> _filterAppointments(
      List<AppointmentModel> all, String tab) {
    final now = DateTime.now();
    switch (tab) {
      case 'Upcoming':
        return all
            .where((a) =>
        a.appointmentDate.isAfter(now) &&
            (a.status == AppConstants.statusConfirmed ||
                a.status == AppConstants.statusPending))
            .toList();
      case 'Pending':
        return all
            .where((a) => a.status == AppConstants.statusPending)
            .toList();
      case 'Completed':
        return all
            .where((a) => a.status == AppConstants.statusCompleted)
            .toList();
      case 'Cancelled':
        return all
            .where((a) => a.status == AppConstants.statusCancelled)
            .toList();
      default:
        return all;
    }
  }

  void _showStatusDialog(AppointmentModel appointment) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Update Status'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Patient: ${appointment.patientName}',
                style: AppTextStyles.bodyBold),
            const SizedBox(height: 4),
            Text('${appointment.timeSlot}', style: AppTextStyles.body),
            const SizedBox(height: 16),
            const Text('Select action:', style: AppTextStyles.bodyBold),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          if (appointment.status == AppConstants.statusPending) ...[
            OutlinedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await _firestoreService.updateAppointmentStatus(
                    appointment.id, AppConstants.statusCancelled);
                _showSnackBar('Appointment declined', AppColors.error);
              },
              style:
              OutlinedButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Decline'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await _firestoreService.updateAppointmentStatus(
                    appointment.id, AppConstants.statusConfirmed);
                _showSnackBar('Appointment confirmed!', AppColors.success);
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
                _showSnackBar('Marked as completed!', AppColors.primary);
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.doctorPrimary),
              child: const Text('Mark Complete'),
            ),
        ],
      ),
    );
  }

  void _showPatientCancelDialog(AppointmentModel appointment) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Cancel Appointment'),
        content: Text(
          'Are you sure you want to cancel your appointment with Dr. ${appointment.doctorName}?',
          style: AppTextStyles.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('No, Keep It'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _firestoreService.cancelAppointment(appointment.id);
              _showSnackBar('Appointment cancelled', AppColors.error);
            },
            style:
            ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _startChat(
      AppointmentModel appointment, ap.AuthProvider authProvider) async {
    try {
      final conversationId =
      await _firestoreService.getOrCreateConversation(
        doctorId: appointment.doctorId,
        doctorName: appointment.doctorName,
        doctorPhoto: appointment.doctorPhoto,
        patientId: appointment.patientId,
        patientName: appointment.patientName,
        patientPhoto: appointment.patientPhoto,
      );

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              conversationId: conversationId,
              otherUserName: widget.isDoctor
                  ? appointment.patientName
                  : 'Dr. ${appointment.doctorName}',
              otherUserPhoto: widget.isDoctor
                  ? appointment.patientPhoto
                  : appointment.doctorPhoto,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Failed to open chat: $e', AppColors.error);
      }
    }
  }

  void _showSnackBar(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<ap.AuthProvider>();
    final uid = authProvider.user?.uid ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(gradient: _roleGradient),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_month,
                            color: Colors.white.withOpacity(0.85), size: 22),
                        const SizedBox(width: 10),
                        const Text(
                          'My Appointments',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white54,
                    labelStyle: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13),
                    unselectedLabelStyle: const TextStyle(fontSize: 13),
                    indicator: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    indicatorPadding: const EdgeInsets.symmetric(
                        horizontal: 4, vertical: 6),
                    tabAlignment: TabAlignment.start,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    tabs: _tabs.map((t) => Tab(text: t)).toList(),
                  ),
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ),

          Expanded(
            child: StreamBuilder<List<AppointmentModel>>(
              stream: widget.isDoctor
                  ? _firestoreService.getDoctorAppointments(uid)
                  : _firestoreService.getPatientAppointments(uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(color: _roleColor),
                  );
                }

                final allAppointments = snapshot.data ?? [];

                return TabBarView(
                  controller: _tabController,
                  children: _tabs.map((tab) {
                    final filtered =
                    _filterAppointments(allAppointments, tab);

                    if (filtered.isEmpty) {
                      return _EmptyState(
                        tab: tab,
                        isDoctor: widget.isDoctor,
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) {
                        final appt = filtered[i];
                        return _AppointmentDetailCard(
                          appointment: appt,
                          isDoctor: widget.isDoctor,
                          onStatusUpdate: widget.isDoctor
                              ? () => _showStatusDialog(appt)
                              : null,
                          onCancel: !widget.isDoctor &&
                              appt.status !=
                                  AppConstants.statusCancelled &&
                              appt.status !=
                                  AppConstants.statusCompleted
                              ? () => _showPatientCancelDialog(appt)
                              : null,
                          onChat: () => _startChat(appt, authProvider),
                        );
                      },
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AppointmentDetailCard extends StatelessWidget {
  final AppointmentModel appointment;
  final bool isDoctor;
  final VoidCallback? onStatusUpdate;
  final VoidCallback? onCancel;
  final VoidCallback? onChat;

  const _AppointmentDetailCard({
    required this.appointment,
    required this.isDoctor,
    this.onStatusUpdate,
    this.onCancel,
    this.onChat,
  });

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Status color strip
          Container(
            height: 5,
            decoration: BoxDecoration(
              color: _statusColor(appointment.status),
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(18)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: AppColors.primary.withOpacity(0.1),
                      backgroundImage: isDoctor
                          ? (appointment.patientPhoto != null
                          ? NetworkImage(appointment.patientPhoto!)
                          : null)
                          : (appointment.doctorPhoto != null
                          ? NetworkImage(appointment.doctorPhoto!)
                          : null),
                      child: (isDoctor
                          ? appointment.patientPhoto
                          : appointment.doctorPhoto) ==
                          null
                          ? Icon(
                        isDoctor
                            ? Icons.person
                            : Icons.medical_services,
                        color: AppColors.primary,
                      )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isDoctor
                                ? appointment.patientName
                                : 'Dr. ${appointment.doctorName}',
                            style: AppTextStyles.bodyBold
                                .copyWith(fontSize: 16),
                          ),
                          Text(
                            appointment.specialization,
                            style: AppTextStyles.caption
                                .copyWith(color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(status: appointment.status),
                  ],
                ),

                const SizedBox(height: 16),
                const Divider(height: 1, color: Color(0xFFF0F4FF)),
                const SizedBox(height: 14),

                _InfoRow(
                  icon: Icons.calendar_month_outlined,
                  label: 'Date',
                  value: _formatDate(appointment.appointmentDate),
                ),
                const SizedBox(height: 8),
                _InfoRow(
                  icon: Icons.access_time_outlined,
                  label: 'Time',
                  value: appointment.timeSlot,
                ),
                const SizedBox(height: 8),
                _InfoRow(
                  icon: Icons.currency_rupee,
                  label: 'Fee',
                  value: '₹${appointment.fee.toInt()}',
                ),

                if (appointment.symptoms != null &&
                    appointment.symptoms!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.note_alt_outlined,
                    label: 'Symptoms',
                    value: appointment.symptoms!,
                  ),
                ],

                if (appointment.notes != null &&
                    appointment.notes!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.comment_outlined,
                    label: 'Notes',
                    value: appointment.notes!,
                  ),
                ],

                // Action buttons
                if (onStatusUpdate != null ||
                    onCancel != null ||
                    onChat != null) ...[
                  const SizedBox(height: 14),
                  const Divider(height: 1, color: Color(0xFFF0F4FF)),
                  const SizedBox(height: 12),

                  // Status update / Cancel buttons
                  if (onCancel != null || onStatusUpdate != null)
                    Row(
                      children: [
                        if (onCancel != null)
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: onCancel,
                              icon: const Icon(Icons.cancel_outlined,
                                  size: 16),
                              label: const Text('Cancel'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                                side: const BorderSide(
                                    color: AppColors.error),
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                        if (onStatusUpdate != null)
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: onStatusUpdate,
                              icon: const Icon(Icons.edit_outlined,
                                  size: 16),
                              label: const Text('Update Status'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.doctorPrimary,
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                      ],
                    ),

                  // Chat button — shown for both doctor and patient
                  if (onChat != null) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: onChat,
                        icon: const Icon(Icons.chat_bubble_outline,
                            size: 16),
                        label: Text(
                          isDoctor
                              ? 'Chat with Patient'
                              : 'Chat with Doctor',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDoctor
                              ? AppColors.doctorPrimary
                              : AppColors.patientPrimary,
                          side: BorderSide(
                            color: isDoctor
                                ? AppColors.doctorPrimary
                                : AppColors.patientPrimary,
                          ),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'confirmed':
        return AppColors.success;
      case 'completed':
        return AppColors.primary;
      case 'cancelled':
        return AppColors.error;
      default:
        return AppColors.warning;
    }
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.textLight),
        const SizedBox(width: 8),
        Text('$label: ', style: AppTextStyles.caption),
        Expanded(
          child: Text(
            value,
            style:
            AppTextStyles.body.copyWith(color: AppColors.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String tab;
  final bool isDoctor;

  const _EmptyState({required this.tab, required this.isDoctor});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    String msg;
    switch (tab) {
      case 'Upcoming':
        icon = Icons.calendar_month_outlined;
        msg = isDoctor
            ? 'No upcoming appointments'
            : 'No upcoming appointments.\nBook a doctor to get started!';
        break;
      case 'Pending':
        icon = Icons.schedule;
        msg = 'No pending appointments';
        break;
      case 'Completed':
        icon = Icons.task_alt;
        msg = 'No completed appointments yet';
        break;
      case 'Cancelled':
        icon = Icons.cancel_outlined;
        msg = 'No cancelled appointments';
        break;
      default:
        icon = Icons.calendar_today;
        msg = 'No appointments';
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.textLight.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: AppColors.textLight),
            ),
            const SizedBox(height: 16),
            Text(
              msg,
              textAlign: TextAlign.center,
              style: AppTextStyles.body,
            ),
          ],
        ),
      ),
    );
  }
}