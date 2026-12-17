import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/app_error.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/common.dart';

String _origin() => Uri.base.origin;

/// Two-column auth layout: brand panel + form card (single column on mobile).
class _AuthLayout extends StatelessWidget {
  const _AuthLayout({required this.title, required this.subtitle, required this.child});
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= IrxBreakpoints.tablet;
    final t = Theme.of(context).textTheme;
    final form = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(IrxSpace.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (!wide) ...[
              Align(alignment: Alignment.centerLeft, child: InkWell(onTap: () => context.go('/'), child: const IrxLogo(color: IrxColors.ink))),
              const SizedBox(height: IrxSpace.xl),
            ],
            Text(title, style: t.headlineMedium),
            const SizedBox(height: 6),
            Text(subtitle, style: t.bodyMedium?.copyWith(color: IrxColors.slate)),
            const SizedBox(height: IrxSpace.lg),
            child,
          ]),
        ),
      ),
    );
    return Scaffold(
      body: wide
          ? Row(children: [
              Expanded(
                flex: 5,
                child: Container(
                  color: IrxColors.ink,
                  padding: const EdgeInsets.all(IrxSpace.xxl),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    InkWell(onTap: () => context.go('/'), child: const IrxLogo()),
                    const Spacer(),
                    Text('Check existing industrial stock before buying new.',
                        style: t.displaySmall?.copyWith(color: Colors.white)),
                    const SizedBox(height: IrxSpace.lg),
                    for (final line in const [
                      'Search surplus spare parts by exact manufacturer reference',
                      'Compare stock, condition and pickup distance across Catalonia',
                      'Ask suppliers to confirm availability before you dispatch anyone',
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(children: [
                          const Icon(Icons.arrow_forward, color: IrxColors.mint, size: 18),
                          const SizedBox(width: 10),
                          Expanded(child: Text(line, style: const TextStyle(color: Colors.white70, fontSize: 15))),
                        ]),
                      ),
                    const Spacer(),
                    const Text('University demonstration · fictional suppliers and inventory',
                        style: TextStyle(color: Colors.white38, fontSize: 12)),
                  ]),
                ),
              ),
              Expanded(flex: 6, child: ColoredBox(color: IrxColors.paper, child: form)),
            ])
          : ColoredBox(color: IrxColors.paper, child: form),
    );
  }
}

String? _emailValidator(String? v) {
  final s = v?.trim() ?? '';
  if (s.isEmpty) return 'Enter your e-mail address.';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) return 'Enter a valid e-mail address.';
  return null;
}

String? passwordStrength(String? v) {
  final s = v ?? '';
  if (s.length < 8) return 'Use at least 8 characters.';
  if (!RegExp(r'[A-Za-z]').hasMatch(s) || !RegExp(r'\d').hasMatch(s)) return 'Include letters and at least one number.';
  return null;
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.from});
  final String? from;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.services.session.signIn(_email.text, _password.text);
      // Router redirect sends the user back to `from` once the session loads.
    } catch (e) {
      setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthLayout(
      title: 'Sign in',
      subtitle: widget.from != null ? 'Sign in to continue. You will return to where you were.' : 'Welcome back to IRX.',
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_error != null) ...[Notice(text: _error!, tone: NoticeTone.error, icon: Icons.error_outline), const SizedBox(height: IrxSpace.md)],
            TextFormField(
              controller: _email,
              decoration: const InputDecoration(labelText: 'Work e-mail'),
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              validator: _emailValidator,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: IrxSpace.md),
            TextFormField(
              controller: _password,
              decoration: InputDecoration(
                labelText: 'Password',
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                ),
              ),
              obscureText: _obscure,
              autofillHints: const [AutofillHints.password],
              validator: (v) => (v ?? '').isEmpty ? 'Enter your password.' : null,
              onFieldSubmitted: (_) => _submit(),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: () => context.go('/forgot-password'), child: const Text('Forgot password?')),
            ),
            const SizedBox(height: IrxSpace.xs),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Sign in'),
            ),
            const SizedBox(height: IrxSpace.lg),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('New to IRX?'),
              TextButton(
                onPressed: () => context.go(widget.from == null ? '/register' : '/register?from=${Uri.encodeComponent(widget.from!)}'),
                child: const Text('Create an account'),
              ),
            ]),
            TextButton(onPressed: () => context.go('/catalogue'), child: const Text('Browse the catalogue without signing in')),
          ]),
        ),
      ),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.from});
  final String? from;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _c = {
    for (final k in ['first_name', 'last_name', 'email', 'password', 'company_name', 'company_city', 'job_title', 'phone'])
      k: TextEditingController(),
  };
  bool _busy = false;
  bool _accepted = false;
  String? _error;
  bool _checkEmail = false;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_accepted) {
      setState(() => _error = 'Confirm that you understand this is a demonstration marketplace.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final immediate = await context.services.session.register(
        email: _c['email']!.text,
        password: _c['password']!.text,
        emailRedirectTo: '${_origin()}/login',
        profile: {
          for (final k in ['first_name', 'last_name', 'company_name', 'company_city', 'job_title', 'phone'])
            if (_c[k]!.text.trim().isNotEmpty) k: _c[k]!.text.trim(),
        },
      );
      if (!immediate && mounted) setState(() => _checkEmail = true);
    } catch (e) {
      setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(String key, String label, {String? Function(String?)? validator, bool obscure = false, List<String>? hints, TextInputType? type}) =>
      TextFormField(
        controller: _c[key],
        decoration: InputDecoration(labelText: label),
        validator: validator,
        obscureText: obscure,
        autofillHints: hints,
        keyboardType: type,
        textInputAction: TextInputAction.next,
      );

  String? _required(String? v) => (v?.trim().isEmpty ?? true) ? 'Required.' : null;

  @override
  Widget build(BuildContext context) {
    if (_checkEmail) {
      return _AuthLayout(
        title: 'Confirm your e-mail',
        subtitle: 'We sent a confirmation link to ${_c['email']!.text.trim()}.',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Notice(text: 'Open the link to activate your account, then sign in. New accounts are buyer accounts; supplier access is granted separately by the IRX team.'),
          const SizedBox(height: IrxSpace.lg),
          FilledButton(onPressed: () => context.go('/login'), child: const Text('Go to sign in')),
        ]),
      );
    }
    return _AuthLayout(
      title: 'Create your account',
      subtitle: 'Search surplus parts and request availability from Catalan suppliers.',
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_error != null) ...[Notice(text: _error!, tone: NoticeTone.error, icon: Icons.error_outline), const SizedBox(height: IrxSpace.md)],
            Row(children: [
              Expanded(child: _field('first_name', 'First name', validator: _required, hints: const [AutofillHints.givenName])),
              const SizedBox(width: IrxSpace.sm),
              Expanded(child: _field('last_name', 'Last name', validator: _required, hints: const [AutofillHints.familyName])),
            ]),
            const SizedBox(height: IrxSpace.md),
            _field('email', 'Work e-mail', validator: _emailValidator, hints: const [AutofillHints.email], type: TextInputType.emailAddress),
            const SizedBox(height: IrxSpace.md),
            _field('password', 'Password (min. 8 characters, letters and a number)',
                validator: passwordStrength, obscure: true, hints: const [AutofillHints.newPassword]),
            const SizedBox(height: IrxSpace.md),
            _field('company_name', 'Company', validator: _required, hints: const [AutofillHints.organizationName]),
            const SizedBox(height: IrxSpace.md),
            Row(children: [
              Expanded(child: _field('company_city', 'Company city', validator: _required)),
              const SizedBox(width: IrxSpace.sm),
              Expanded(child: _field('job_title', 'Job title')),
            ]),
            const SizedBox(height: IrxSpace.md),
            _field('phone', 'Phone (optional)', hints: const [AutofillHints.telephoneNumber], type: TextInputType.phone),
            const SizedBox(height: IrxSpace.sm),
            CheckboxListTile(
              value: _accepted,
              onChanged: (v) => setState(() => _accepted = v ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('I understand IRX is a university demonstration with fictional inventory, and requests are not purchases.',
                  style: TextStyle(fontSize: 13)),
            ),
            const SizedBox(height: IrxSpace.sm),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Create account'),
            ),
            const SizedBox(height: IrxSpace.md),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('Already registered?'),
              TextButton(onPressed: () => context.go('/login'), child: const Text('Sign in')),
            ]),
          ]),
        ),
      ),
    );
  }
}

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;
  bool _sent = false;
  String? _error;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.services.session.sendPasswordReset(_email.text, redirectTo: '${_origin()}/reset-password');
      setState(() => _sent = true);
    } catch (e) {
      setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _AuthLayout(
        title: 'Reset your password',
        subtitle: 'We will e-mail you a secure link to choose a new password.',
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_sent)
              const Notice(
                tone: NoticeTone.success,
                icon: Icons.mark_email_read_outlined,
                text: 'If an account exists for that address, a reset link is on its way. Check your inbox and spam folder.',
              )
            else ...[
              if (_error != null) ...[Notice(text: _error!, tone: NoticeTone.error), const SizedBox(height: IrxSpace.md)],
              TextFormField(controller: _email, decoration: const InputDecoration(labelText: 'Work e-mail'), validator: _emailValidator),
              const SizedBox(height: IrxSpace.md),
              FilledButton(onPressed: _busy ? null : _submit, child: const Text('Send reset link')),
            ],
            const SizedBox(height: IrxSpace.md),
            TextButton(onPressed: () => context.go('/login'), child: const Text('Back to sign in')),
          ]),
        ),
      );
}

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _p1 = TextEditingController();
  final _p2 = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await context.services.session.updatePassword(_p1.text);
      if (mounted) {
        showSnack(context, 'Password updated.');
        context.go('/account');
      }
    } catch (e) {
      setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.services.session;
    if (!session.isSignedIn) {
      return _AuthLayout(
        title: 'Reset link expired',
        subtitle: 'Open the most recent link from your e-mail, or request a new one.',
        child: FilledButton(onPressed: () => context.go('/forgot-password'), child: const Text('Request a new link')),
      );
    }
    return _AuthLayout(
      title: 'Choose a new password',
      subtitle: 'For ${session.user?.email ?? 'your account'}.',
      child: Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (_error != null) ...[Notice(text: _error!, tone: NoticeTone.error), const SizedBox(height: IrxSpace.md)],
          TextFormField(controller: _p1, obscureText: true, decoration: const InputDecoration(labelText: 'New password'), validator: passwordStrength),
          const SizedBox(height: IrxSpace.md),
          TextFormField(
            controller: _p2,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Repeat new password'),
            validator: (v) => v != _p1.text ? 'Passwords do not match.' : null,
          ),
          const SizedBox(height: IrxSpace.md),
          FilledButton(onPressed: _busy ? null : _submit, child: const Text('Update password')),
        ]),
      ),
    );
  }
}

class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(body: LoadingView(label: 'Restoring your session…'));
}

class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: MessageView(
          icon: Icons.search_off,
          title: 'Page not found',
          message: 'The address may be mistyped or the page has moved.',
          action: FilledButton(onPressed: () => context.go('/'), child: const Text('Go to the marketplace')),
        ),
      );
}
