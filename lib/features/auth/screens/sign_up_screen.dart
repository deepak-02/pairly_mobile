import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/bloc/connectivity_cubit.dart';
import '../../../theme/theme_tokens.dart';
import '../../../utils/input_validators.dart';
import '../../../widgets/pairly_button.dart';
import '../../../widgets/pairly_logo_mark.dart';
import '../../../widgets/pairly_status_banner.dart';
import '../../../widgets/pairly_text_field.dart';
import '../bloc/auth_bloc.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _dobController = TextEditingController();

  DateTime? _selectedDob;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _hasSubmitted = false;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _dobError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _dobController.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final initial = _selectedDob ?? DateTime(now.year - 25, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1900, 1, 1),
      lastDate: DateTime(now.year, now.month, now.day),
      helpText: 'Select date of birth',
    );
    if (picked == null || !mounted) return;

    setState(() {
      _selectedDob = DateTime(picked.year, picked.month, picked.day);
      _dobController.text = InputValidators.formatIsoDate(_selectedDob!);
      _dobError = InputValidators.validateDateOfBirth(_selectedDob);
    });
  }

  /// Re-evaluates inline field errors after edits once validation is active.
  void _revalidateIfNeeded() {
    context.read<AuthBloc>().add(AuthErrorCleared());
    if (!_hasSubmitted) return;
    setState(() {
      _emailError = InputValidators.validateEmail(_emailController.text);
      _passwordError = InputValidators.validateSignUpPassword(
        _passwordController.text,
      );
      _confirmError = InputValidators.validateConfirmPassword(
        _passwordController.text,
        _confirmPasswordController.text,
      );
      _dobError = InputValidators.validateDateOfBirth(_selectedDob);
    });
  }

  /// Validates every registration field and dispatches AuthSignUpRequested when valid.
  void _submitSignUp() {
    final isOnline = context.read<ConnectivityCubit>().state.isOnline;
    if (!isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Connect to the internet to create an account.'),
        ),
      );
      return;
    }

    final emailError = InputValidators.validateEmail(_emailController.text);
    final passwordError = InputValidators.validateSignUpPassword(
      _passwordController.text,
    );
    final confirmError = InputValidators.validateConfirmPassword(
      _passwordController.text,
      _confirmPasswordController.text,
    );
    final dobError = InputValidators.validateDateOfBirth(_selectedDob);

    setState(() {
      _hasSubmitted = true;
      _emailError = emailError;
      _passwordError = passwordError;
      _confirmError = confirmError;
      _dobError = dobError;
    });

    if (emailError != null ||
        passwordError != null ||
        confirmError != null ||
        dobError != null) {
      return;
    }

    context.read<AuthBloc>().add(
      SignupRequested(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        dateOfBirth: _selectedDob!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final hasUnderageError =
        _dobError != null &&
        _selectedDob != null &&
        InputValidators.calculateAge(_selectedDob!) <
            InputValidators.minimumAdultAge;
    final dobHelper = _selectedDob != null && _dobError == null
        ? 'Calculated age: ${InputValidators.calculateAge(_selectedDob!)} years · Never shown publicly'
        : 'Never shown publicly';

    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<AuthBloc, AuthState>(
          listenWhen: (prev, curr) =>
              prev is! AuthAuthenticated && curr is AuthAuthenticated,
          listener: (_, _) {
            // Pop back to root so AppRouter immediately reveals Complete Profile.
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
          builder: (context, state) {
            final isSubmitting = state is AuthSubmitting;
            final errorMessage = switch (state) {
              AuthError(:final message) => message,
              InvalidCredentials(:final message) => message,
              AuthUnauthenticated(:final message) => message,
              _ => null,
            };
            final submitBlocked = isSubmitting || hasUnderageError;

            return LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: PairlySpacing.xl,
                    vertical: PairlySpacing.section,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight:
                          (constraints.maxHeight - PairlySpacing.section * 2)
                              .clamp(0, double.infinity),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const PairlyWordmark(iconSize: 26),
                            const SizedBox(height: PairlySpacing.sm),
                            Text(
                              'Create your account',
                              style: context.textTheme.headlineLarge,
                            ),
                            const SizedBox(height: PairlySpacing.xs),
                            Text(
                              'Pairly is strictly for adults aged 18 and above. Your date of birth is private and used only to verify eligibility and calculate your age.',
                              style: context.textTheme.bodyMedium,
                            ),
                            const SizedBox(height: PairlySpacing.lg),
                            if (errorMessage != null) ...[
                              PairlyStatusBanner(
                                message: errorMessage,
                                variant: PairlyBannerVariant.error,
                              ),
                              const SizedBox(height: PairlySpacing.md),
                            ],
                            PairlyTextField(
                              label: 'Email',
                              controller: _emailController,
                              hintText: 'you@example.com',
                              errorText: _emailError,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              enabled: !isSubmitting,
                              onChanged: (_) => _revalidateIfNeeded(),
                            ),
                            const SizedBox(height: PairlySpacing.md),
                            PairlyTextField(
                              label: 'Password',
                              controller: _passwordController,
                              hintText: 'At least 8 characters',
                              helperText:
                                  'Use 8+ characters with a mix of letters and numbers.',
                              errorText: _passwordError,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.newPassword],
                              enabled: !isSubmitting,
                              onChanged: (_) => _revalidateIfNeeded(),
                              suffixWidget: IconButton(
                                tooltip: _obscurePassword
                                    ? 'Show password'
                                    : 'Hide password',
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 20,
                                  color: scheme.onSurfaceVariant,
                                ),
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                              ),
                            ),
                            const SizedBox(height: PairlySpacing.md),
                            PairlyTextField(
                              label: 'Confirm password',
                              controller: _confirmPasswordController,
                              hintText: 'Re-enter your password',
                              errorText: _confirmError,
                              obscureText: _obscureConfirm,
                              textInputAction: TextInputAction.done,
                              enabled: !isSubmitting,
                              onChanged: (_) => _revalidateIfNeeded(),
                              suffixWidget: IconButton(
                                tooltip: _obscureConfirm
                                    ? 'Show password'
                                    : 'Hide password',
                                icon: Icon(
                                  _obscureConfirm
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 20,
                                  color: scheme.onSurfaceVariant,
                                ),
                                onPressed: () => setState(
                                  () => _obscureConfirm = !_obscureConfirm,
                                ),
                              ),
                            ),
                            const SizedBox(height: PairlySpacing.md),
                            PairlyTextField(
                              label: 'Date of birth (18+ required)',
                              controller: _dobController,
                              hintText: 'YYYY-MM-DD',
                              helperText: dobHelper,
                              errorText: _dobError,
                              errorIcon: hasUnderageError
                                  ? Icons.block
                                  : Icons.error_outline,
                              prefixIcon: Icons.calendar_today_outlined,
                              readOnly: true,
                              enabled: !isSubmitting,
                              onTap: _pickDateOfBirth,
                            ),
                            const SizedBox(height: PairlySpacing.lg),
                            PairlyButton(
                              label: 'Create Account',
                              loadingLabel: 'Creating account...',
                              isLoading: isSubmitting,
                              expand: true,
                              onPressed: submitBlocked ? null : _submitSignUp,
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: PairlySpacing.lg),
                          child: Container(
                            padding: const EdgeInsets.only(
                              top: PairlySpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(color: scheme.outlineVariant),
                              ),
                            ),
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Already have an account?',
                                  style: context.textTheme.bodyMedium,
                                ),
                                TextButton(
                                  onPressed: isSubmitting
                                      ? null
                                      : () => Navigator.of(context).pop(),
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(
                                      0,
                                      PairlySpacing.minTouchTarget,
                                    ),
                                  ),
                                  child: Text(
                                    'Sign In',
                                    style: context.textTheme.labelLarge
                                        ?.copyWith(color: scheme.primary),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
