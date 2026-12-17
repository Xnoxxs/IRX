import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/app_error.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_pages.dart' show passwordStrength;

class AccountPage extends StatelessWidget {
  const AccountPage({super.key, this.supplierDenied = false});
  final bool supplierDenied;

  @override
  Widget build(BuildContext context) {
    final session = context.services.session;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final p = session.profile;
        if (p == null) {
          return PageBody(
            child: ErrorView(message: session.loadError ?? 'Profile unavailable.', onRetry: session.refresh),
          );
        }
        final wide = MediaQuery.sizeOf(context).width >= IrxBreakpoints.tablet;
        final side = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SurfaceCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: IrxColors.ink,
                child: Text(p.initials, style: const TextStyle(color: IrxColors.mint, fontWeight: FontWeight.w700, fontSize: 18)),
              ),
              const SizedBox(height: 12),
              Text(p.fullName, style: Theme.of(context).textTheme.titleLarge),
              Text(p.email, style: Theme.of(context).textTheme.bodySmall),
              if (p.companyName != null) ...[
                const SizedBox(height: 8),
                Text([p.jobTitle, p.companyName].whereType<String>().join(' · ')),
              ],
              const SizedBox(height: 12),
              session.isSupplier
                  ? Pill('Supplier account', fg: IrxColors.green, bg: IrxColors.greenTint, icon: Icons.verified_user_outlined)
                  : Pill('Buyer account', fg: IrxColors.ink, bg: IrxColors.paper, icon: Icons.person_outline),
            ]),
          ),
          const SizedBox(height: IrxSpace.md),
          if (session.isSupplier)
            Container(
              padding: const EdgeInsets.all(IrxSpace.lg),
              decoration: BoxDecoration(color: IrxColors.ink, borderRadius: BorderRadius.circular(IrxRadius.surface)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(session.supplier!.businessName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 6),
                const Text('Manage inventory, incoming requests and exchanges.', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: IrxSpace.md),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: IrxColors.mint, foregroundColor: IrxColors.ink),
                  onPressed: () => context.go('/supplier'),
                  child: const Text('Open supplier dashboard'),
                ),
              ]),
            ),
          if (session.isSupplier) const SizedBox(height: IrxSpace.md),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: const Text('My requests'),
                subtitle: const Text('History and status tracking'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.go('/account/requests'),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: IrxColors.danger),
                title: const Text('Sign out', style: TextStyle(color: IrxColors.danger)),
                onTap: () async {
                  await session.signOut();
                  if (context.mounted) context.go('/');
                },
              ),
            ]),
          ),
        ]);
        final main = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (supplierDenied) ...[
            const Notice(
              tone: NoticeTone.warning,
              icon: Icons.lock_outline,
              text: 'The supplier dashboard is only available to approved supplier accounts. Contact the IRX team to list surplus stock.',
            ),
            const SizedBox(height: IrxSpace.md),
          ],
          _ProfileForm(key: ValueKey(p.id)),
          const SizedBox(height: IrxSpace.lg),
          if (session.isSupplier) ...[_SupplierProfileForm(key: ValueKey(session.supplier!.id)), const SizedBox(height: IrxSpace.lg)],
          const _PasswordForm(),
        ]);
        return PageBody(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const PageHeader(eyebrow: 'Account', title: 'Account & profile', subtitle: 'Your personal and company details as shared with suppliers you contact.'),
            if (wide)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 320, child: side),
                const SizedBox(width: IrxSpace.lg),
                Expanded(child: main),
              ])
            else
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [side, const SizedBox(height: IrxSpace.lg), main]),
          ]),
        );
      },
    );
  }
}

class _ProfileForm extends StatefulWidget {
  const _ProfileForm({super.key});

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _c;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = context.services.session.profile!;
    _c = {
      'first_name': TextEditingController(text: p.firstName),
      'last_name': TextEditingController(text: p.lastName),
      'phone': TextEditingController(text: p.phone ?? ''),
      'job_title': TextEditingController(text: p.jobTitle ?? ''),
      'company_name': TextEditingController(text: p.companyName ?? ''),
      'company_city': TextEditingController(text: p.companyCity ?? ''),
      'company_tax_id': TextEditingController(text: p.companyTaxId ?? ''),
    };
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final s = context.services;
    try {
      await s.accounts.updateProfile(s.session.profile!.id, {
        for (final e in _c.entries)
          e.key: e.key.startsWith('first') || e.key.startsWith('last') ? e.value.text.trim() : (e.value.text.trim().isEmpty ? null : e.value.text.trim()),
      });
      await s.session.refresh();
      if (mounted) showSnack(context, 'Profile saved.');
    } catch (e) {
      if (mounted) showSnack(context, describeError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _f(String k, String label, {bool required = false, int max = 120}) => TextFormField(
        controller: _c[k],
        decoration: InputDecoration(labelText: label),
        maxLength: max,
        buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
        validator: required ? (v) => (v?.trim().isEmpty ?? true) ? 'Required.' : null : null,
      );

  @override
  Widget build(BuildContext context) {
    final p = context.services.session.profile!;
    final two = MediaQuery.sizeOf(context).width >= IrxBreakpoints.mobile;
    Widget pair(Widget a, Widget b) => two
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)])
        : Column(children: [a, const SizedBox(height: 12), b]);
    return SurfaceCard(
      child: Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Personal & company information', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: IrxSpace.md),
          pair(_f('first_name', 'First name', required: true, max: 80), _f('last_name', 'Last name', required: true, max: 80)),
          const SizedBox(height: 12),
          pair(
            TextFormField(
              initialValue: p.email,
              readOnly: true,
              enabled: false,
              decoration: const InputDecoration(labelText: 'E-mail (sign-in)', helperText: 'Managed by authentication; contact support to change.'),
            ),
            _f('phone', 'Phone', max: 32),
          ),
          const SizedBox(height: 12),
          pair(_f('company_name', 'Company', max: 160), _f('job_title', 'Job title')),
          const SizedBox(height: 12),
          pair(_f('company_city', 'Company city'), _f('company_tax_id', 'Company tax ID (NIF)', max: 20)),
          const SizedBox(height: IrxSpace.md),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'Saving…' : 'Save changes')),
          ),
        ]),
      ),
    );
  }
}

class _SupplierProfileForm extends StatefulWidget {
  const _SupplierProfileForm({super.key});

  @override
  State<_SupplierProfileForm> createState() => _SupplierProfileFormState();
}

class _SupplierProfileFormState extends State<_SupplierProfileForm> {
  late final Map<String, TextEditingController> _c;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = context.services.session.supplier!;
    _c = {
      'business_name': TextEditingController(text: s.businessName),
      'city': TextEditingController(text: s.city),
      'address': TextEditingController(text: s.address ?? ''),
      'public_phone': TextEditingController(text: s.publicPhone ?? ''),
      'public_email': TextEditingController(text: s.publicEmail ?? ''),
      'description': TextEditingController(text: s.description ?? ''),
    };
  }

  Future<void> _save() async {
    if (_c['business_name']!.text.trim().length < 2 || _c['city']!.text.trim().isEmpty) {
      showSnack(context, 'Business name and city are required.', error: true);
      return;
    }
    setState(() => _busy = true);
    final s = context.services;
    try {
      await s.accounts.updateSupplier(s.session.supplier!.id, {
        for (final e in _c.entries) e.key: e.value.text.trim().isEmpty ? null : e.value.text.trim(),
      });
      await s.session.refresh();
      if (mounted) showSnack(context, 'Supplier profile saved.');
    } catch (e) {
      if (mounted) showSnack(context, describeError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SurfaceCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Public supplier profile', style: Theme.of(context).textTheme.titleLarge),
          Text('Shown to buyers on your listings.', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: IrxSpace.md),
          TextField(controller: _c['business_name'], decoration: const InputDecoration(labelText: 'Business name')),
          const SizedBox(height: 12),
          TextField(controller: _c['city'], decoration: const InputDecoration(labelText: 'City')),
          const SizedBox(height: 12),
          TextField(controller: _c['address'], decoration: const InputDecoration(labelText: 'Main address')),
          const SizedBox(height: 12),
          TextField(controller: _c['public_phone'], decoration: const InputDecoration(labelText: 'Public phone')),
          const SizedBox(height: 12),
          TextField(controller: _c['public_email'], decoration: const InputDecoration(labelText: 'Public e-mail')),
          const SizedBox(height: 12),
          TextField(controller: _c['description'], maxLines: 3, decoration: const InputDecoration(labelText: 'Description')),
          const SizedBox(height: IrxSpace.md),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'Saving…' : 'Save supplier profile')),
          ),
        ]),
      );
}

class _PasswordForm extends StatefulWidget {
  const _PasswordForm();

  @override
  State<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends State<_PasswordForm> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await context.services.session.changePassword(_current.text, _next.text);
      _current.clear();
      _next.clear();
      _repeat.clear();
      if (mounted) showSnack(context, 'Password changed.');
    } catch (e) {
      if (mounted) showSnack(context, describeError(e).replaceFirst('Incorrect e-mail or password.', 'Current password is incorrect.'), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SurfaceCard(
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Password', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: IrxSpace.md),
            TextFormField(
              controller: _current,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current password'),
              validator: (v) => (v ?? '').isEmpty ? 'Enter your current password.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _next, obscureText: true, decoration: const InputDecoration(labelText: 'New password'), validator: passwordStrength),
            const SizedBox(height: 12),
            TextFormField(
              controller: _repeat,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Repeat new password'),
              validator: (v) => v != _next.text ? 'Passwords do not match.' : null,
            ),
            const SizedBox(height: IrxSpace.md),
            Row(children: [
              TextButton(
                onPressed: () async {
                  final s = context.services.session;
                  try {
                    await s.sendPasswordReset(s.user!.email!, redirectTo: '${Uri.base.origin}/reset-password');
                    if (context.mounted) showSnack(context, 'Reset link sent to ${s.user!.email}.');
                  } catch (e) {
                    if (context.mounted) showSnack(context, describeError(e), error: true);
                  }
                },
                child: const Text('Forgot current password?'),
              ),
              const Spacer(),
              FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'Updating…' : 'Change password')),
            ]),
          ]),
        ),
      );
}
