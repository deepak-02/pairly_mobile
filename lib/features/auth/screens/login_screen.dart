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
import 'sign_up_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _hasSubmitted = false;
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Validates email and password inline before dispatching AuthLoginRequested.
  void _submitLogin() {
    final isOnline = context.read<ConnectivityCubit>().state.isOnline;
    if (!isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connect to the internet to sign in.')),
      );
      return;
    }

    final emailError = InputValidators.validateEmail(_emailController.text);
    final passwordError = InputValidators.validateLoginPassword(
      _passwordController.text,
    );

    setState(() {
      _hasSubmitted = true;
      _emailError = emailError;
      _passwordError = passwordError;
    });

    if (emailError != null || passwordError != null) return;

    context.read<AuthBloc>().add(
      LoginRequested(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      ),
    );
  }

  /// Re-validates field errors live once the user has attempted to submit.
  void _handleFieldChanged() {
    context.read<AuthBloc>().add(AuthErrorCleared());
    if (!_hasSubmitted) return;
    setState(() {
      _emailError = InputValidators.validateEmail(_emailController.text);
      _passwordError = InputValidators.validateLoginPassword(
        _passwordController.text,
      );
    });
  }

  void _openSignUp() {
    context.read<AuthBloc>().add(AuthErrorCleared());
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const SignUpScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            final isSubmitting = state is AuthSubmitting;
            final errorMessage = switch (state) {
              InvalidCredentials(:final message) => message,
              AuthError(:final message) => message,
              AuthUnauthenticated(:final message) => message,
              _ => null,
            };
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
                            const SizedBox(height: PairlySpacing.sm),
                            const PairlyWordmark(iconSize: 28),
                            const SizedBox(height: PairlySpacing.md),
                            Text(
                              'Welcome back',
                              style: context.textTheme.displayLarge,
                            ),
                            const SizedBox(height: PairlySpacing.xs),
                            Text(
                              'Sign in with your email and password to continue.',
                              style: context.textTheme.bodyMedium,
                            ),
                            const SizedBox(height: PairlySpacing.xl),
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
                              prefixIcon: Icons.mail_outline,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              enabled: !isSubmitting,
                              onChanged: (_) => _handleFieldChanged(),
                            ),
                            const SizedBox(height: PairlySpacing.md),
                            PairlyTextField(
                              label: 'Password',
                              controller: _passwordController,
                              hintText: 'Enter your password',
                              errorText: _passwordError,
                              prefixIcon: Icons.lock_outline,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              enabled: !isSubmitting,
                              onChanged: (_) => _handleFieldChanged(),
                              onSubmitted: (_) => _submitLogin(),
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
                            const SizedBox(height: PairlySpacing.lg),
                            PairlyButton(
                              label: 'Sign In',
                              loadingLabel: 'Signing in...',
                              isLoading: isSubmitting,
                              expand: true,
                              onPressed: isSubmitting ? null : _submitLogin,
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: PairlySpacing.xl),
                          child: Container(
                            padding: const EdgeInsets.only(
                              top: PairlySpacing.md,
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
                                  'New to Pairly?',
                                  style: context.textTheme.bodyMedium,
                                ),
                                TextButton(
                                  onPressed: isSubmitting ? null : _openSignUp,
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(
                                      0,
                                      PairlySpacing.minTouchTarget,
                                    ),
                                  ),
                                  child: Text(
                                    'Create an Account',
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
