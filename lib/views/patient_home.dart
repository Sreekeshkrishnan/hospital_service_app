import 'package:flutter/material.dart';
import 'package:hospital_service_app/views/profile_screen.dart';
import 'package:provider/provider.dart';
import '../../services/auth_provider.dart' as ap;
import '../../services/firestore_service.dart';
import '../../models/doctor_model.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'appointments_screen.dart';
import 'chat_list_screen.dart';
import 'doctor_details_screen.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}
class _PatientHomeScreenState extends State<PatientHomeScreen> {
  int _currentIndex = 0;
  String _searchQuery = '';
  String? _selectedSpecialization;
  final FirestoreService _firestoreService = FirestoreService();
  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning! 🌅';
    if (hour < 17) return 'Good Afternoon! ☀️';
    return 'Good Evening! 🌙';
  }
  final List<String> _specializations = [
    'All',
    ...AppConstants.specializations,
  ];

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<ap.AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildHomeTab(authProvider),
          const AppointmentsScreen(isDoctor: false),
          const ChatListScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: HospitalBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        activeColor: AppColors.patientPrimary,
        items: [
          HospitalNavItem(
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
            label: 'Home',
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
            icon: Icons.person_outline,
            selectedIcon: Icons.person,
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab(ap.AuthProvider authProvider) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 180,
          floating: false,
          pinned: true,
          backgroundColor: Colors.transparent,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(
                gradient: AppColors.patientGradient,
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: -30,
                    right: -30,
                    child: Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.07),
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _getGreeting(),
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.85),
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    authProvider.displayName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              GestureDetector(
                                onTap: () => setState(() => _currentIndex = 3),
                                child: CircleAvatar(
                                  radius: 24,
                                  backgroundColor: Colors.white.withOpacity(
                                    0.2,
                                  ),
                                  backgroundImage: authProvider.photoUrl != null
                                      ? NetworkImage(authProvider.photoUrl!)
                                      : null,
                                  child: authProvider.photoUrl == null
                                      ? Text(
                                          authProvider.displayName.isNotEmpty
                                              ? authProvider.displayName[0]
                                                    .toUpperCase()
                                              : 'P',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 18,
                                          ),
                                        )
                                      : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: TextField(
                              onChanged: (v) =>
                                  setState(() => _searchQuery = v),
                              decoration: const InputDecoration(
                                hintText: 'Search doctors, specializations...',
                                prefixIcon: Icon(
                                  Icons.search,
                                  color: AppColors.textLight,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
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
                Row(
                  children: [
                    _StatCard(
                      label: 'Appointments',
                      icon: Icons.calendar_month,
                      color: AppColors.patientPrimary,
                      onTap: () => setState(() => _currentIndex = 1),
                    ),
                    const SizedBox(width: 12),
                    _StatCard(
                      label: 'Messages',
                      icon: Icons.chat,
                      color: AppColors.primary,
                      onTap: () => setState(() => _currentIndex = 2),
                    ),
                    const SizedBox(width: 12),
                    _StatCard(
                      label: 'Profile',
                      icon: Icons.person,
                      color: AppColors.accent,
                      onTap: () => setState(() => _currentIndex = 3),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'Browse Specializations',
                  style: AppTextStyles.heading3,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 40,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _specializations.length,
                    itemBuilder: (ctx, i) {
                      final spec = _specializations[i];
                      final isSelected =
                          _selectedSpecialization == spec ||
                          (spec == 'All' && _selectedSpecialization == null);
                      return GestureDetector(
                        onTap: () => setState(
                          () => _selectedSpecialization = spec == 'All'
                              ? null
                              : spec,
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? AppColors.patientGradient
                                : null,
                            color: isSelected ? null : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: isSelected
                                ? null
                                : Border.all(color: const Color(0xFFDDE8F8)),
                          ),
                          child: Text(
                            spec,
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
                    },
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Available Doctors',
                      style: AppTextStyles.heading3,
                    ),
                    Text(
                      _selectedSpecialization ?? 'All',
                      style: const TextStyle(
                        color: AppColors.patientPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
        StreamBuilder<List<DoctorModel>>(
          stream: _selectedSpecialization != null
              ? _firestoreService.getDoctorsBySpecialization(
                  _selectedSpecialization!,
                )
              : _firestoreService.getAllDoctors(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SliverToBoxAdapter(
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppColors.patientPrimary,
                  ),
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 60,
                          color: AppColors.textLight.withOpacity(0.5),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No doctors found',
                          style: AppTextStyles.body,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            var doctors = snapshot.data!;
            if (_searchQuery.isNotEmpty) {
              doctors = doctors
                  .where(
                    (d) =>
                        d.name.toLowerCase().contains(
                          _searchQuery.toLowerCase(),
                        ) ||
                        d.specialization.toLowerCase().contains(
                          _searchQuery.toLowerCase(),
                        ),
                  )
                  .toList();
            }

            return SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => DoctorCard(
                    doctor: doctors[i],
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DoctorDetailsScreen(doctor: doctors[i]),
                      ),
                    ),
                  ),
                  childCount: doctors.length,
                ),
              ),
            );
          },
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 20)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _StatCard({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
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
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
