import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:no_pain_no_grad/gym/core/const/appgradients.dart';
import 'package:no_pain_no_grad/gym/view/admin_view/features/overview/view/overview_page.dart';
import 'package:no_pain_no_grad/gym/view/barworker_view/features/barworker/view/Screen.dart';
import 'package:no_pain_no_grad/gym/view/barworker_view/features/barworker/cubit/cubit.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/core/repository/coach_bar_availability.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/home/view/home.dart';
import 'package:no_pain_no_grad/gym/view/customer_view/features/log_in/cubit/auth_cubit.dart';
import 'package:no_pain_no_grad/gym/view/coach_view/features/4d/view/screen_4d.dart';

typedef LoginDestinationBuilder = Widget? Function(String role);

Widget? loginDestinationForRole(String role) {
  if (role == 'admin') return const AdminOverviewPage();
  if (role == 'coach') return const Screen4D(large: true);
  if (role == 'barWorker') {
    return BlocProvider<GymCubit>(
      create: (_) => GymCubit(),
      child: const Shell(),
    );
  }
  if (role == 'client') return const CustomerHome();
  return null;
}

class LoginPage extends StatefulWidget {
  const LoginPage({this.destinationBuilder, super.key});

  final LoginDestinationBuilder? destinationBuilder;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  String _selectedRole = "user"; // "user" أو "admin"
  bool _hasNavigated = false;

  bool barActive = true;
  StreamSubscription<bool>? _barServiceSub;

  @override
  void initState() {
    super.initState();
    _watchBarStatus();
  }

  void _watchBarStatus() {
    _barServiceSub = coachBarAvailabilityStream().listen(
      (active) {
        if (!mounted) return;
        setState(() => barActive = active);
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!mounted) return;
        setState(() => barActive = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to verify bar availability: $error')),
        );
      },
    );
  }

  @override
  void dispose() {
    _barServiceSub?.cancel();
    _idController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthSuccessState) {
          if (_hasNavigated) return;
          final targetPage = widget.destinationBuilder == null
              ? loginDestinationForRole(state.role)
              : widget.destinationBuilder!(state.role);
          if (targetPage == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Unsupported account role')),
            );
            return;
          }

          _hasNavigated = true;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => targetPage),
          );
        } else if (state is AuthErrorState) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      },
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: AppGradients.plateBackground,
          ),
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.asset(
                          'assets/images/nexus_logo.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "NEXUS",
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        color: Color.fromARGB(255, 3, 6, 10),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Welcome back. Sign in to your gym.",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.normal,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 24),

                    CustomTextField(
                      hintText: 'Member ID or phone',
                      controller: _idController,
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      hintText: 'Password',
                      isPassword: true,
                      controller: _passwordController,
                    ),
                    const SizedBox(height: 14),

                    // اختيار نوع الحساب (User / Admin)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFFE3ECEA),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _buildRoleOption(
                                  label: "User",
                                  value: "user",
                                  icon: Icons.person_outline,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: _buildRoleOption(
                                  label: "Coach",
                                  value: "coach",
                                  icon: Icons.fitness_center,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              if (barActive) ...[
                                Expanded(
                                  child: _buildRoleOption(
                                    label: "Bar",
                                    value: "barWorker",
                                    icon: Icons.local_bar_outlined,
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Expanded(
                                child: _buildRoleOption(
                                  label: "Admin",
                                  value: "admin",
                                  icon: Icons.admin_panel_settings_outlined,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    BlocBuilder<AuthCubit, AuthState>(
                      builder: (context, state) {
                        final isLoading = state is AuthLoadingState;
                        return SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: isLoading
                                ? null
                                : () => context.read<AuthCubit>().login(
                                      _idController.text,
                                      _passwordController.text,
                                      role: _selectedRole,
                                    ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF4877B),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Sign in',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      fontFamily: 'Inter',
                                    ),
                                  ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFE3ECEA),
                          width: 1,
                        ),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.vpn_key_rounded,
                            color: Color(0xFFF4877B),
                            size: 20,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Your account was created by your gym when you subscribed. It stays active for as long as your membership does.",
                              style: TextStyle(
                                color: Color(0xFF3B4652),
                                fontSize: 12,
                                height: 1.5,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Forgot your password? Ask the front desk.",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.normal,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleOption({
    required String label,
    required String value,
    required IconData icon,
  }) {
    final isSelected = _selectedRole == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedRole = value),
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF4877B) : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? Colors.white : const Color(0xFF6B7886),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontFamily: 'Inter',
                color: isSelected ? Colors.white : const Color(0xFF1D2733),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CustomTextField extends StatefulWidget {
  final String hintText;
  final bool isPassword;
  final TextEditingController? controller;

  const CustomTextField({
    super.key,
    required this.hintText,
    this.isPassword = false,
    this.controller,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  bool _obscureText = true;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: widget.isPassword ? _obscureText : false,
      decoration: InputDecoration(
        hintText: widget.hintText,
        hintStyle: const TextStyle(
          color: Color(0xFF6B7886),
          fontSize: 14,
          fontFamily: 'Inter',
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        suffixIcon: widget.isPassword
            ? IconButton(
                icon: Icon(
                  _obscureText ? Icons.visibility_off : Icons.visibility,
                  color: const Color(0xFF6B7886),
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _obscureText = !_obscureText;
                  });
                },
              )
            : null,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFFE3ECEA),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFFF4877B),
            width: 1.5,
          ),
        ),
      ),
      style: const TextStyle(
        color: Color(0xFF1D2733),
        fontSize: 14,
        fontFamily: 'Inter',
      ),
    );
  }
}
