import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_provider.dart' as ap;
import '../../models/doctor_model.dart';
import '../../models/patient_model.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  // Shared
  late TextEditingController _nameController;
  late TextEditingController _phoneController;

  // Doctor
  late TextEditingController _hospitalController;
  late TextEditingController _feeController;
  late TextEditingController _bioController;
  late int _yearsExp;
  late String _specialization;

  // Patient
  late TextEditingController _addressController;
  late int? _age;
  late String? _gender;
  late String? _bloodGroup;
  final TextEditingController _medHistoryController = TextEditingController();
  final TextEditingController _allergyController = TextEditingController();
  late List<String> _medHistory;
  late List<String> _allergies;

  @override
  void initState() {
    super.initState();
    final authProvider = context.read<ap.AuthProvider>();
    final isDoctor = authProvider.isDoctor;

    if (isDoctor) {
      final doc = authProvider.doctorProfile;
      _nameController = TextEditingController(text: doc?.name ?? '');
      _phoneController = TextEditingController(text: doc?.phone ?? '');
      _hospitalController = TextEditingController(text: doc?.hospital ?? '');
      _feeController = TextEditingController(
          text: doc?.consultationFee.toInt().toString() ?? '500');
      _bioController = TextEditingController(text: doc?.bio ?? '');
      _yearsExp = doc?.yearsExperience ?? 0;
      _specialization =
          doc?.specialization ?? AppConstants.specializations.first;
      // Initialize patient fields as empty
      _addressController = TextEditingController();
      _age = null;
      _gender = null;
      _bloodGroup = null;
      _medHistory = [];
      _allergies = [];
    } else {
      final pat = authProvider.patientProfile;
      _nameController = TextEditingController(text: pat?.name ?? '');
      _phoneController = TextEditingController(text: pat?.phone ?? '');
      _addressController = TextEditingController(text: pat?.address ?? '');
      _age = pat?.age;
      _gender = pat?.gender;
      _bloodGroup = pat?.bloodGroup;
      _medHistory = List<String>.from(pat?.medicalHistory ?? []);
      _allergies = List<String>.from(pat?.allergies ?? []);
      // Initialize doctor fields as empty
      _hospitalController = TextEditingController();
      _feeController = TextEditingController(text: '500');
      _bioController = TextEditingController();
      _yearsExp = 0;
      _specialization = AppConstants.specializations.first;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _hospitalController.dispose();
    _feeController.dispose();
    _bioController.dispose();
    _addressController.dispose();
    _medHistoryController.dispose();
    _allergyController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<ap.AuthProvider>();
    bool success;

    if (authProvider.isDoctor) {
      final doctor = authProvider.doctorProfile!.copyWith(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        hospital: _hospitalController.text.trim(),
        consultationFee:
            double.tryParse(_feeController.text) ?? 500.0,
        bio: _bioController.text.trim(),
        yearsExperience: _yearsExp,
        specialization: _specialization,
      );
      success = await authProvider.updateDoctorProfile(doctor);
    } else {
      final patient = authProvider.patientProfile!.copyWith(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        age: _age,
        gender: _gender,
        bloodGroup: _bloodGroup,
        medicalHistory: _medHistory,
        allergies: _allergies,
      );
      success = await authProvider.updatePatientProfile(patient);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            success ? 'Profile updated!' : 'Failed to update profile'),
        backgroundColor: success ? AppColors.success : AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
      if (success) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<ap.AuthProvider>();
    final isDoctor = authProvider.isDoctor;
    final primaryColor =
        isDoctor ? AppColors.doctorPrimary : AppColors.patientPrimary;
    final gradient =
        isDoctor ? AppColors.doctorGradient : AppColors.patientGradient;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: LoadingOverlay(
        isLoading: authProvider.isLoading,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                decoration: BoxDecoration(gradient: gradient),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 20, 20),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios,
                              color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const Expanded(
                          child: Text(
                            'Edit Profile',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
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
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Common fields
                      _sectionTitle('Basic Information', primaryColor),
                      const SizedBox(height: 12),
                      CustomTextField(
                        label: isDoctor ? 'Full Name (without Dr.)' : 'Full Name',
                        controller: _nameController,
                        prefixIcon: const Icon(Icons.person_outline,
                            color: AppColors.textLight),
                        validator: (v) =>
                            v?.isEmpty == true ? 'Name is required' : null,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        label: 'Phone Number',
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        prefixIcon: const Icon(Icons.phone_outlined,
                            color: AppColors.textLight),
                      ),

                      const SizedBox(height: 24),

                      // Doctor fields
                      if (isDoctor) ...[
                        _sectionTitle('Professional Details', primaryColor),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: _specialization,
                          decoration: _dropdownDecoration('Specialization'),
                          items: AppConstants.specializations
                              .map((s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(s, style: const TextStyle(fontSize: 14)),
                                  ))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _specialization = v!),
                        ),
                        const SizedBox(height: 12),
                        CustomTextField(
                          label: 'Hospital / Clinic Name',
                          controller: _hospitalController,
                          prefixIcon: const Icon(Icons.local_hospital_outlined,
                              color: AppColors.textLight),
                        ),
                        const SizedBox(height: 12),
                        CustomTextField(
                          label: 'Consultation Fee (₹)',
                          controller: _feeController,
                          keyboardType: TextInputType.number,
                          prefixIcon: const Icon(Icons.currency_rupee,
                              color: AppColors.textLight),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.workspace_premium_outlined,
                                color: AppColors.textLight, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Years of Experience: $_yearsExp',
                                style: AppTextStyles.bodyBold,
                              ),
                            ),
                            _CounterButton(
                              icon: Icons.remove,
                              onTap: () {
                                if (_yearsExp > 0) {
                                  setState(() => _yearsExp--);
                                }
                              },
                            ),
                            const SizedBox(width: 8),
                            _CounterButton(
                              icon: Icons.add,
                              onTap: () => setState(() => _yearsExp++),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        CustomTextField(
                          label: 'Bio / About Me',
                          controller: _bioController,
                          maxLines: 4,
                          prefixIcon: const Icon(Icons.description_outlined,
                              color: AppColors.textLight),
                        ),
                      ],

                      // Patient fields
                      if (!isDoctor) ...[
                        _sectionTitle('Personal Information', primaryColor),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _gender,
                                hint: const Text('Gender'),
                                decoration: _dropdownDecoration('Gender'),
                                items: ['Male', 'Female', 'Other']
                                    .map((g) => DropdownMenuItem(
                                          value: g,
                                          child: Text(g),
                                        ))
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => _gender = v),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _bloodGroup,
                                hint: const Text('Blood Group'),
                                decoration: _dropdownDecoration('Blood Group'),
                                items: [
                                  'A+', 'A-', 'B+', 'B-',
                                  'AB+', 'AB-', 'O+', 'O-'
                                ]
                                    .map((bg) => DropdownMenuItem(
                                          value: bg,
                                          child: Text(bg),
                                        ))
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => _bloodGroup = v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.cake_outlined,
                                color: AppColors.textLight, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Age: ${_age ?? 'Not set'}',
                                style: AppTextStyles.bodyBold,
                              ),
                            ),
                            _CounterButton(
                              icon: Icons.remove,
                              onTap: () {
                                if (_age != null && _age! > 0) {
                                  setState(() => _age = _age! - 1);
                                }
                              },
                            ),
                            const SizedBox(width: 8),
                            _CounterButton(
                              icon: Icons.add,
                              onTap: () =>
                                  setState(() => _age = (_age ?? 17) + 1),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        CustomTextField(
                          label: 'Address',
                          controller: _addressController,
                          maxLines: 2,
                          prefixIcon: const Icon(Icons.location_on_outlined,
                              color: AppColors.textLight),
                        ),

                        const SizedBox(height: 24),
                        _sectionTitle('Medical History', primaryColor),
                        const SizedBox(height: 12),

                        // Medical history chips
                        if (_medHistory.isNotEmpty)
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: _medHistory
                                .map((h) => Chip(
                                      label: Text(h,
                                          style: const TextStyle(
                                              fontSize: 12)),
                                      onDeleted: () => setState(
                                          () => _medHistory.remove(h)),
                                      backgroundColor:
                                          primaryColor.withOpacity(0.1),
                                    ))
                                .toList(),
                          ),

                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: CustomTextField(
                                label: 'Add condition',
                                controller: _medHistoryController,
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () {
                                final text =
                                    _medHistoryController.text.trim();
                                if (text.isNotEmpty) {
                                  setState(() {
                                    _medHistory.add(text);
                                    _medHistoryController.clear();
                                  });
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  padding: const EdgeInsets.all(14)),
                              child: const Icon(Icons.add, size: 20),
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),
                        _sectionTitle('Allergies', primaryColor),
                        const SizedBox(height: 12),

                        // Allergy chips
                        if (_allergies.isNotEmpty)
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: _allergies
                                .map((a) => Chip(
                                      label: Text(a,
                                          style: const TextStyle(
                                              fontSize: 12)),
                                      onDeleted: () => setState(
                                          () => _allergies.remove(a)),
                                      backgroundColor:
                                          AppColors.error.withOpacity(0.1),
                                      labelStyle: const TextStyle(
                                          color: AppColors.error),
                                    ))
                                .toList(),
                          ),

                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: CustomTextField(
                                label: 'Add allergy',
                                controller: _allergyController,
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () {
                                final text =
                                    _allergyController.text.trim();
                                if (text.isNotEmpty) {
                                  setState(() {
                                    _allergies.add(text);
                                    _allergyController.clear();
                                  });
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.error,
                                  padding: const EdgeInsets.all(14)),
                              child: const Icon(Icons.add, size: 20),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _saveProfile,
                          icon: const Icon(Icons.save_outlined),
                          label: const Text(
                            'Save Changes',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, Color color) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }

  InputDecoration _dropdownDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFDDE8F8)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFDDE8F8)),
      ),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }
}

class _CounterButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CounterButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: AppColors.primary),
      ),
    );
  }
}
