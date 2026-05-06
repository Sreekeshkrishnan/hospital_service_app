import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hospital_service_app/views/splash_screen.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/auth_provider.dart' as ap;
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _pickAndUploadPhoto(
      BuildContext context, ap.AuthProvider authProvider) async {
    final picker = ImagePicker();
    final result = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take Photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (result == null) return;

    final picked = await picker.pickImage(source: result, imageQuality: 75);
    if (picked == null) return;

    final success =
        await authProvider.uploadProfilePhoto(File(picked.path));

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            success ? 'Profile photo updated!' : 'Failed to upload photo'),
        backgroundColor: success ? AppColors.success : AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    }
  }

  Future<void> _signOut(BuildContext context, ap.AuthProvider authProvider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await authProvider.signOut();
      if (context.mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const SplashScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<ap.AuthProvider>();
    final isDoctor = authProvider.isDoctor;
    final doctor = authProvider.doctorProfile;
    final patient = authProvider.patientProfile;

    final gradient =
        isDoctor ? AppColors.doctorGradient : AppColors.patientGradient;
    final primaryColor =
        isDoctor ? AppColors.doctorPrimary : AppColors.patientPrimary;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                Container(
                  height: 200,
                  decoration: BoxDecoration(gradient: gradient),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: Row(
                        children: [
                          const Text(
                            'My Profile',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const EditProfileScreen()),
                            ),
                            icon: const Icon(Icons.edit_outlined,
                                color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -50,
                  child: GestureDetector(
                    onTap: () =>
                        _pickAndUploadPhoto(context, authProvider),
                    child: Stack(
                      children: [
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: CircleAvatar(
                            radius: 48,
                            backgroundColor: primaryColor.withOpacity(0.1),
                            backgroundImage: authProvider.photoUrl != null
                                ? CachedNetworkImageProvider(
                                    authProvider.photoUrl!)
                                : null,
                            child: authProvider.photoUrl == null
                                ? Text(
                                    authProvider.displayName.isNotEmpty
                                        ? authProvider.displayName[0]
                                            .toUpperCase()
                                        : '?',
                                    style: TextStyle(
                                      color: primaryColor,
                                      fontSize: 38,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        Positioned(
                          right: 4,
                          bottom: 4,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: primaryColor,
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(Icons.camera_alt,
                                color: Colors.white, size: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 68, 20, 0),
              child: Column(
                children: [
                  // Name & Role
                  Text(
                    isDoctor
                        ? 'Dr. ${authProvider.displayName}'
                        : authProvider.displayName,
                    style: AppTextStyles.heading2,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isDoctor
                          ? doctor?.specialization ?? 'Doctor'
                          : 'Patient',
                      style: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    authProvider.user?.email ?? '',
                    style: AppTextStyles.caption,
                  ),

                  // Doctor stats
                  if (isDoctor && doctor != null) ...[
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        _StatCard2(
                          label: 'Rating',
                          value: '${doctor.rating}⭐',
                          color: primaryColor,
                        ),
                        const SizedBox(width: 12),
                        _StatCard2(
                          label: 'Patients',
                          value: '${doctor.totalPatients}+',
                          color: primaryColor,
                        ),
                        const SizedBox(width: 12),
                        _StatCard2(
                          label: 'Experience',
                          value: '${doctor.yearsExperience} Yrs',
                          color: primaryColor,
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Info cards
                  if (isDoctor && doctor != null) ...[
                    _InfoCard(
                      title: 'Professional Info',
                      primaryColor: primaryColor,
                      children: [
                        _InfoItem(
                            icon: Icons.local_hospital_outlined,
                            label: 'Hospital',
                            value: doctor.hospital ?? 'Not set'),
                        _InfoItem(
                            icon: Icons.phone_outlined,
                            label: 'Phone',
                            value: doctor.phone ?? 'Not set'),
                        _InfoItem(
                            icon: Icons.currency_rupee,
                            label: 'Consultation Fee',
                            value: '₹${doctor.consultationFee.toInt()}'),
                        _InfoItem(
                            icon: Icons.calendar_today_outlined,
                            label: 'Working Days',
                            value: doctor.availableDays.isEmpty
                                ? 'Not set'
                                : doctor.availableDays
                                    .map((d) => d.substring(0, 3))
                                    .join(', ')),
                      ],
                    ),
                    if (doctor.bio != null && doctor.bio!.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _InfoCard(
                        title: 'About',
                        primaryColor: primaryColor,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(doctor.bio!,
                                style: AppTextStyles.body),
                          ),
                        ],
                      ),
                    ],
                  ],

                  if (!isDoctor && patient != null) ...[
                    _InfoCard(
                      title: 'Personal Info',
                      primaryColor: primaryColor,
                      children: [
                        _InfoItem(
                            icon: Icons.cake_outlined,
                            label: 'Age',
                            value: patient.age != null
                                ? '${patient.age} years'
                                : 'Not set'),
                        _InfoItem(
                            icon: Icons.person_outline,
                            label: 'Gender',
                            value: patient.gender ?? 'Not set'),
                        _InfoItem(
                            icon: Icons.bloodtype_outlined,
                            label: 'Blood Group',
                            value: patient.bloodGroup ?? 'Not set'),
                        _InfoItem(
                            icon: Icons.phone_outlined,
                            label: 'Phone',
                            value: patient.phone ?? 'Not set'),
                        _InfoItem(
                            icon: Icons.location_on_outlined,
                            label: 'Address',
                            value: patient.address ?? 'Not set'),
                      ],
                    ),
                    if (patient.medicalHistory.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _InfoCard(
                        title: 'Medical History',
                        primaryColor: primaryColor,
                        children: patient.medicalHistory
                            .map((h) => Padding(
                                  padding:
                                      const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    children: [
                                      Icon(Icons.circle,
                                          size: 8, color: primaryColor),
                                      const SizedBox(width: 8),
                                      Text(h, style: AppTextStyles.body),
                                    ],
                                  ),
                                ))
                            .toList(),
                      ),
                    ],
                    if (patient.allergies.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _InfoCard(
                        title: 'Allergies',
                        primaryColor: primaryColor,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: patient.allergies
                                .map((a) => Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.error
                                            .withOpacity(0.1),
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                      child: Text(a,
                                          style: const TextStyle(
                                              color: AppColors.error,
                                              fontSize: 12,
                                              fontWeight:
                                                  FontWeight.w600)),
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                    ],
                  ],

                  const SizedBox(height: 24),

                  // Options
                  _OptionItem(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    onTap: () {},
                  ),
                  _OptionItem(
                    icon: Icons.help_outline,
                    label: 'Help & Support',
                    onTap: () {},
                  ),
                  _OptionItem(
                    icon: Icons.privacy_tip_outlined,
                    label: 'Privacy Policy',
                    onTap: () {},
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _signOut(context, authProvider),
                      icon: const Icon(Icons.logout, color: AppColors.error),
                      label: const Text('Sign Out',
                          style: TextStyle(color: AppColors.error)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: AppColors.error),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard2 extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatCard2(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
            ),
          ],
        ),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: color)),
            const SizedBox(height: 2),
            Text(label, style: AppTextStyles.caption),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final Color primaryColor;
  final List<Widget> children;

  const _InfoCard({
    required this.title,
    required this.primaryColor,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04), blurRadius: 10),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                  color: primaryColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(title,
                  style: AppTextStyles.bodyBold.copyWith(fontSize: 15)),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoItem(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textLight),
          const SizedBox(width: 10),
          SizedBox(
            width: 110,
            child: Text(label, style: AppTextStyles.caption),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.body.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _OptionItem(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.textSecondary),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label, style: AppTextStyles.bodyBold),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textLight),
          ],
        ),
      ),
    );
  }
}
