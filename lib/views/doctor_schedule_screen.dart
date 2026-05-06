import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_provider.dart' as ap;
import '../../services/firestore_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';

class DoctorScheduleScreen extends StatefulWidget {
  const DoctorScheduleScreen({super.key});

  @override
  State<DoctorScheduleScreen> createState() => _DoctorScheduleScreenState();
}

class _DoctorScheduleScreenState extends State<DoctorScheduleScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  final List<String> _allDays = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
  ];

  final List<String> _allSlots = [
    '09:00 AM', '09:30 AM', '10:00 AM', '10:30 AM',
    '11:00 AM', '11:30 AM', '12:00 PM', '12:30 PM',
    '02:00 PM', '02:30 PM', '03:00 PM', '03:30 PM',
    '04:00 PM', '04:30 PM', '05:00 PM', '05:30 PM',
    '06:00 PM', '06:30 PM',
  ];

  late List<String> _selectedDays;
  late Map<String, List<String>> _selectedSlots;
  bool _saving = false;
  String? _activeDay;

  @override
  void initState() {
    super.initState();
    final doctor = context.read<ap.AuthProvider>().doctorProfile;
    _selectedDays = List<String>.from(doctor?.availableDays ?? []);
    _selectedSlots = Map<String, List<String>>.from(
      (doctor?.availableSlots ?? {}).map(
        (k, v) => MapEntry(k, List<String>.from(v)),
      ),
    );
    _activeDay = _selectedDays.isNotEmpty ? _selectedDays.first : null;
  }

  Future<void> _saveSchedule() async {
    setState(() => _saving = true);
    final authProvider = context.read<ap.AuthProvider>();
    final doctor = authProvider.doctorProfile;
    if (doctor == null) return;

    try {
      final updated = doctor.copyWith(
        availableDays: _selectedDays,
        availableSlots: _selectedSlots,
      );
      await authProvider.updateDoctorProfile(updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Schedule updated successfully!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toggleDay(String day) {
    setState(() {
      if (_selectedDays.contains(day)) {
        _selectedDays.remove(day);
        _selectedSlots.remove(day);
        if (_activeDay == day) {
          _activeDay = _selectedDays.isNotEmpty ? _selectedDays.first : null;
        }
      } else {
        _selectedDays.add(day);
        _selectedSlots[day] = [];
        _activeDay = day;
      }
    });
  }

  void _toggleSlot(String day, String slot) {
    setState(() {
      if (!_selectedSlots.containsKey(day)) {
        _selectedSlots[day] = [];
      }
      if (_selectedSlots[day]!.contains(slot)) {
        _selectedSlots[day]!.remove(slot);
      } else {
        _selectedSlots[day]!.add(slot);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: LoadingOverlay(
        isLoading: _saving,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                decoration: const BoxDecoration(gradient: AppColors.doctorGradient),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Manage Schedule',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Set your available days and time slots',
                          style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Working Days
                    _SectionHeader(
                      title: 'Working Days',
                      subtitle: 'Tap to toggle availability',
                      icon: Icons.calendar_today,
                      color: AppColors.doctorPrimary,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _allDays.map((day) {
                        final selected = _selectedDays.contains(day);
                        final isActive = _activeDay == day;
                        return GestureDetector(
                          onTap: () => _toggleDay(day),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              gradient: selected ? AppColors.doctorGradient : null,
                              color: selected ? null : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isActive
                                    ? Colors.white
                                    : selected
                                        ? Colors.transparent
                                        : const Color(0xFFDDE8F8),
                                width: isActive ? 2 : 1,
                              ),
                              boxShadow: selected
                                  ? [
                                      BoxShadow(
                                        color: AppColors.doctorPrimary.withOpacity(0.3),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      )
                                    ]
                                  : null,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (selected)
                                  const Icon(Icons.check_circle, color: Colors.white, size: 14),
                                if (selected) const SizedBox(width: 4),
                                Text(
                                  day.substring(0, 3),
                                  style: TextStyle(
                                    color: selected ? Colors.white : AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 24),

                    // Day selector for slots
                    if (_selectedDays.isNotEmpty) ...[
                      _SectionHeader(
                        title: 'Time Slots',
                        subtitle: 'Select available time slots per day',
                        icon: Icons.access_time,
                        color: AppColors.doctorPrimary,
                      ),
                      const SizedBox(height: 12),

                      // Day tabs
                      SizedBox(
                        height: 38,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _selectedDays.length,
                          itemBuilder: (ctx, i) {
                            final day = _selectedDays[i];
                            final isActive = _activeDay == day;
                            final slotCount = _selectedSlots[day]?.length ?? 0;
                            return GestureDetector(
                              onTap: () => setState(() => _activeDay = day),
                              child: Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isActive ? AppColors.doctorPrimary : Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isActive
                                        ? AppColors.doctorPrimary
                                        : const Color(0xFFDDE8F8),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      day.substring(0, 3),
                                      style: TextStyle(
                                        color: isActive ? Colors.white : AppColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                    if (slotCount > 0) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.all(3),
                                        decoration: BoxDecoration(
                                          color: isActive
                                              ? Colors.white.withOpacity(0.25)
                                              : AppColors.doctorPrimary.withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '$slotCount',
                                          style: TextStyle(
                                            color: isActive ? Colors.white : AppColors.doctorPrimary,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 12),

                      if (_activeDay != null) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    _activeDay!,
                                    style: AppTextStyles.bodyBold,
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${_selectedSlots[_activeDay]?.length ?? 0} slots selected',
                                    style: const TextStyle(
                                      color: AppColors.doctorPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _allSlots.map((slot) {
                                  final selected =
                                      _selectedSlots[_activeDay]?.contains(slot) ?? false;
                                  return GestureDetector(
                                    onTap: () => _toggleSlot(_activeDay!, slot),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 150),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 7),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? AppColors.doctorPrimary
                                            : Colors.grey.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: selected
                                              ? AppColors.doctorPrimary
                                              : const Color(0xFFDDE8F8),
                                        ),
                                      ),
                                      child: Text(
                                        slot,
                                        style: TextStyle(
                                          color: selected ? Colors.white : AppColors.textSecondary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.orange.shade100),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline, color: AppColors.warning),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Please select at least one working day to configure time slots.',
                                style: TextStyle(color: AppColors.textSecondary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 32),

                    // Save button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _saveSchedule,
                        icon: const Icon(Icons.save_outlined),
                        label: const Text(
                          'Save Schedule',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.doctorPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: AppTextStyles.bodyBold.copyWith(fontSize: 15)),
            Text(subtitle, style: AppTextStyles.caption),
          ],
        ),
      ],
    );
  }
}
