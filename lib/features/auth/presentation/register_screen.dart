import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/analytics/analytics.dart';
import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/navigation/app_routes.dart';
import 'package:heritage_lens/core/theme/app_text_styles.dart';
import 'package:heritage_lens/core/widgets/app_button.dart';
import 'package:heritage_lens/core/widgets/app_text_field.dart';
import 'package:heritage_lens/core/widgets/app_toast.dart';
import 'package:heritage_lens/features/auth/application/auth_providers.dart';
import 'package:heritage_lens/features/auth/domain/auth_exception.dart';
import 'package:heritage_lens/features/auth/domain/auth_validators.dart';
import 'package:heritage_lens/features/auth/presentation/google_button.dart';
import 'package:material_ui/material_ui.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spacing = MediaQuery.sizeOf(context).height * 0.0075;
    final l10n = context.l10n;
    final validators = AuthValidators(l10n);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 34),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUnfocus,
            child: SingleChildScrollView(
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: spacing * 8),
                    GestureDetector(
                      onTap: () => context.goToDiscover(),
                      child: Icon(Icons.arrow_back, semanticLabel: l10n.actionBack),
                    ),
                    SizedBox(height: spacing * 10),
                    Text(l10n.registerTitle, style: AppText.titleL()),
                    SizedBox(height: spacing),
                    Text(l10n.registerSubtitle, style: AppText.bodyM()),
                    SizedBox(height: spacing * 8),
                    Text(l10n.usernameLabel, style: AppText.emphasis()),
                    SizedBox(height: spacing),
                    AppTextField(
                      label: l10n.usernameHint,
                      validator: validators.username,
                      keyboardType: TextInputType.name,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      placeholder: 'John Doe',
                      controller: _username,
                    ),
                    SizedBox(height: spacing * 4),
                    Text(l10n.emailLabel, style: AppText.emphasis()),
                    SizedBox(height: spacing),
                    AppTextField(
                      label: l10n.emailHint,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      controller: _email,
                      placeholder: 'john.doe@gmail.com',
                      validator: validators.email,
                    ),
                    SizedBox(height: spacing * 4),
                    Text(l10n.passwordLabel, style: AppText.emphasis()),
                    SizedBox(height: spacing),
                    AppTextField(
                      label: l10n.passwordHint,
                      controller: _password,
                      placeholder: '********',
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.newPassword],
                      onSubmitted: _isSubmitting ? null : (_) => _handleRegister(),
                      validator: validators.password,
                    ),
                    SizedBox(height: spacing * 3),
                    Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(l10n.orSeparator, style: AppText.bodyS()),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),
                    SizedBox(height: spacing * 3),
                    GoogleButton(onPressed: _isSubmitting ? null : _handleGoogleSignIn),
                    SizedBox(height: spacing * 8),
                    Row(
                      children: [
                        Text(
                          l10n.hasAccount,
                          style: AppText.bodyS().copyWith(color: Colors.grey[500]),
                        ),
                        SizedBox(width: MediaQuery.sizeOf(context).width * 0.02),
                        GestureDetector(
                          onTap: () => context.goToLogin(),
                          child: Text(
                            l10n.signInLink,
                            style: AppText.emphasis().copyWith(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: spacing * 4),
                    AppButton(
                      width: double.infinity,
                      onPressed: _isSubmitting ? null : _handleRegister,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.actionSubmit),
                    ),
                    SizedBox(height: spacing * 3),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    await _submit(
      () => ref
          .read(authServiceProvider)
          .signUpWithEmailAndPassword(
            email: _email.text.trim(),
            password: _password.text.trim(),
            displayName: _username.text.trim(),
          ),
      successMessage: context.l10n.registerSuccess,
      event: 'sign_up',
      method: 'email',
    );
  }

  Future<void> _handleGoogleSignIn() => _submit(
    () => ref.read(authServiceProvider).signInWithGoogle(),
    event: 'login',
    method: 'google',
  );

  Future<void> _submit(
    Future<void> Function() action, {
    required String event,
    required String method,
    String? successMessage,
  }) async {
    // Read first: signing in redirects away and disposes this screen.
    final analytics = ref.read(analyticsProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    setState(() => _isSubmitting = true);
    try {
      await action();
      analytics.event(event, {'method': method});
      TextInput.finishAutofillContext();
      if (successMessage != null) {
        AppToast.showOn(messenger, successMessage, type: ToastType.success);
      }
    } catch (error) {
      AppToast.showOn(messenger, AuthException.from(error).message(l10n), type: ToastType.error);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}
