import 'package:flutter/material.dart';
import 'package:hospital_service_app/views/patient_home.dart';
import 'package:provider/provider.dart';
import '../../services/auth_provider.dart' as ap;
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'doctor_home.dart';

class RegisterScreen extends StatefulWidget {
  final String role;
  const RegisterScreen({super.key, required this.role});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _phoneController = TextEditingController();

  // Doctor specific
  String _selectedSpecialization = AppConstants.specializations[0];
  final _hospitalController = TextEditingController();
  final _feeController = TextEditingController(text: '500');
  int _yearsExperience = 0;

  // Patient specific
  int? _age;
  String? _selectedGender;
  String? _selectedBloodGroup;

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  bool get isDoctor => widget.role == 'doctor';
  Color get roleColor =>
      isDoctor ? AppColors.doctorPrimary : AppColors.patientPrimary;
  LinearGradient get roleGradient =>
      isDoctor ? AppColors.doctorGradient : AppColors.patientGradient;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _phoneController.dispose();
    _hospitalController.dispose();
    _feeController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<ap.AuthProvider>();
    bool success;

    if (isDoctor) {
      success = await provider.registerDoctor(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        name: _nameController.text.trim(),
        specialization: _selectedSpecialization,
        phone: _phoneController.text.trim(),
        hospital: _hospitalController.text.trim(),
        yearsExperience: _yearsExperience,
        consultationFee: double.tryParse(_feeController.text) ?? 500,
      );
    } else {
      success = await provider.registerPatient(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        age: _age,
        gender: _selectedGender,
        bloodGroup: _selectedBloodGroup,
      );
    }

    if (success && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) =>
              isDoctor ? const DoctorHomeScreen() : const PatientHomeScreen(),
        ),
        (route) => false,
      );
    } else if (mounted && provider.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.error!),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      provider.clearError();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<ap.AuthProvider>();

    return Scaffold(
      body: LoadingOverlay(
        isLoading: authProvider.isLoading,
        child: SingleChildScrollView(
          child: Column(
            children: [
              // Header
              Container(
                height: 200,
                decoration: BoxDecoration(gradient: roleGradient),
                child: Stack(
                  children: [
                    Positioned(
                      top: -40,
                      right: -40,
                      child: Container(
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.07),
                        ),
                      ),
                    ),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.arrow_back_ios,
                                color: Colors.white,
                              ),
                              onPressed: () => Navigator.pop(context),
                              padding: EdgeInsets.zero,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              isDoctor
                                  ? 'Create Doctor Account'
                                  : 'Create Patient Account',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Fill in the details to get started',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SectionTitle(
                        title: 'Personal Information',
                        color: roleColor,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        label: isDoctor
                            ? 'Full Name (without Dr.)'
                            : 'Full Name',
                        controller: _nameController,
                        prefixIcon: const Icon(
                          Icons.person_outline,
                          color: AppColors.textLight,
                        ),
                        validator: (v) =>
                            v?.isEmpty == true ? 'Name is required' : null,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        label: 'Email Address',
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: const Icon(
                          Icons.email_outlined,
                          color: AppColors.textLight,
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty)
                            return 'Email is required';
                          if (!v.contains('@')) return 'Enter a valid email';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        label: 'Phone Number',
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        prefixIcon: const Icon(
                          Icons.phone_outlined,
                          color: AppColors.textLight,
                        ),
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        label: 'Password',
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        prefixIcon: const Icon(
                          Icons.lock_outline,
                          color: AppColors.textLight,
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: AppColors.textLight,
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty)
                            return 'Password required';
                          if (v.length < 6)
                            return 'Password must be 6+ characters';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        label: 'Confirm Password',
                        controller: _confirmPasswordController,
                        obscureText: _obscureConfirm,
                        prefixIcon: const Icon(
                          Icons.lock_outline,
                          color: AppColors.textLight,
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirm
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: AppColors.textLight,
                          ),
                          onPressed: () => setState(
                            () => _obscureConfirm = !_obscureConfirm,
                          ),
                        ),
                        validator: (v) {
                          if (v != _passwordController.text)
                            return 'Passwords do not match';
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),

                      // Role-specific fields
                      if (isDoctor) ...[
                        _SectionTitle(
                          title: 'Professional Details',
                          color: roleColor,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: _selectedSpecialization,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Specialization',
                            prefixIcon: const Icon(
                              Icons.medical_information_outlined,
                              color: AppColors.textLight,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: Color(0xFFDDE8F8),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: Color(0xFFDDE8F8),
                              ),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          items: AppConstants.specializations
                              .map(
                                (s) =>
                                    DropdownMenuItem(value: s, child: Text(s)),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _selectedSpecialization = v!),
                        ),
                        const SizedBox(height: 12),
                        CustomTextField(
                          label: 'Hospital / Clinic Name',
                          controller: _hospitalController,
                          prefixIcon: const Icon(
                            Icons.local_hospital_outlined,
                            color: AppColors.textLight,
                          ),
                        ),
                        const SizedBox(height: 12),
                        CustomTextField(
                          label: 'Consultation Fee (₹)',
                          controller: _feeController,
                          keyboardType: TextInputType.number,
                          prefixIcon: const Icon(
                            Icons.currency_rupee,
                            color: AppColors.textLight,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Years of Experience: $_yearsExperience',
                                style: AppTextStyles.bodyBold,
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                if (_yearsExperience > 0) {
                                  setState(() => _yearsExperience--);
                                }
                              },
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            IconButton(
                              onPressed: () =>
                                  setState(() => _yearsExperience++),
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                      ] else ...[
                        _SectionTitle(
                          title: 'Health Information',
                          color: roleColor,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _selectedGender,
                                isExpanded: true,
                                hint: const Text('Gender'),
                                decoration: InputDecoration(
                                  labelText: 'Gender',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFDDE8F8),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFDDE8F8),
                                    ),
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                ),
                                items: ['Male', 'Female', 'Other']
                                    .map(
                                      (g) => DropdownMenuItem(
                                        value: g,
                                        child: Text(g),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => _selectedGender = v),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _selectedBloodGroup,
                                isExpanded: true,
                                hint: const Text('Blood Group'),
                                decoration: InputDecoration(
                                  labelText: 'Blood Group',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFDDE8F8),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFDDE8F8),
                                    ),
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                ),
                                items:
                                    [
                                          'A+',
                                          'A-',
                                          'B+',
                                          'B-',
                                          'AB+',
                                          'AB-',
                                          'O+',
                                          'O-',
                                        ]
                                        .map(
                                          (bg) => DropdownMenuItem(
                                            value: bg,
                                            child: Text(bg),
                                          ),
                                        )
                                        .toList(),
                                onChanged: (v) =>
                                    setState(() => _selectedBloodGroup = v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Age: ${_age ?? 'Not set'}',
                                style: AppTextStyles.bodyBold,
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                if (_age != null && _age! > 0) {
                                  setState(() => _age = _age! - 1);
                                }
                              },
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            IconButton(
                              onPressed: () =>
                                  setState(() => _age = (_age ?? 17) + 1),
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 32),
                      ElevatedButton(
                        onPressed: _register,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: roleColor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Create Account',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Already have an account? ',
                            style: AppTextStyles.body,
                          ),
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Text(
                              'Sign In',
                              style: TextStyle(
                                color: roleColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final Color color;
  const _SectionTitle({required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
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
}
