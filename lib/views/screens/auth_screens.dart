import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../../providers/auth_viewmodel.dart';

// ------------------------------------------------------------ 01 Splash
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.ube, AppColors.ubeDark],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: AppColors.calamansi,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: const Icon(
                    Icons.calendar_month_outlined,
                    size: 48,
                    color: AppColors.ube,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Kalenderya',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'See it. Reserve it. Pick it up.',
                  style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 13),
                ),
                const Spacer(),
                AppButton(
                  'Get started',
                  style: BtnStyle.yellow,
                  onPressed: () => context.go('/welcome'),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Version 1.0',
                  style: TextStyle(color: Color(0x99FFFFFF), fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------- 02 Welcome
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  int _page = 0;

  static const _slides = [
    (
      'Reserve your ulam\nbefore it runs out',
      'See the daily menu of your karenderya, reserve your meal ahead, and pick it up without the long line.',
    ),
    (
      'Choose your pickup time',
      'Pick a time before the cutoff and pay with GCash, Maya, or cash when you pick up.',
    ),
    (
      'Sell from your own karenderya',
      'Open your store, post the daily menu, and limit portions so you cook only what is reserved.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final last = _page == _slides.length - 1;
    final slide = _slides[_page];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.go('/signup'),
                  child: const Text('Skip'),
                ),
              ),
              const SizedBox(height: 12),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: const BoxDecoration(
                        color: AppColors.ube,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'MENU FOR',
                                style: TextStyle(
                                  color: Color(0xCCFFFFFF),
                                  fontSize: 9,
                                ),
                              ),
                              Text(
                                dateLabel(DateTime.now()),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const Icon(
                            Icons.calendar_today_outlined,
                            color: Colors.white,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                    for (final row in const [
                      ('Chicken Adobo', '₱65'),
                      ('Pinakbet', '₱45'),
                      ('Plain Rice', '₱15'),
                    ])
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            const FoodIcon(size: 34),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    row.$1,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const Text(
                                    'Portions left today',
                                    style: TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Pill(
                              row.$2,
                              bg: AppColors.ubeLight,
                              fg: AppColors.ube,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                slide.$1,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                slide.$2,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _page ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: i == _page ? AppColors.ube : AppColors.line,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              AppButton(
                last ? 'Get started' : 'Next',
                onPressed: () =>
                    last ? context.go('/signup') : setState(() => _page++),
              ),
              TextButton(
                onPressed: () => context.go('/login'),
                child: const Text('I already have an account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ 03 Sign up
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true;
  bool _agree = false;
  AccountRole _role = AccountRole.customer;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthViewModel>();
    final created = await auth.signUp(
      _name.text,
      _phone.text,
      _email.text,
      _pass.text,
      _role,
    );
    if (created && mounted) {
      context.go(_role == AccountRole.seller ? '/open-store' : '/home');
    }
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: Text(
      t,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.muted,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final busy = auth.busy;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleBack(fallback: '/welcome'),
                const SizedBox(height: 18),
                const ScreenTitle('Create your account'),
                const SizedBox(height: 4),
                const Text(
                  'Choose how you will use Kalenderya.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                _label('Account type'),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<AccountRole>(
                    segments: const [
                      ButtonSegment(
                        value: AccountRole.customer,
                        label: Text("I'm a Customer"),
                        icon: Icon(Icons.restaurant_outlined),
                      ),
                      ButtonSegment(
                        value: AccountRole.seller,
                        label: Text("I'm a Seller"),
                        icon: Icon(Icons.storefront_outlined),
                      ),
                    ],
                    selected: {_role},
                    onSelectionChanged: busy
                        ? null
                        : (selection) =>
                              setState(() => _role = selection.first),
                  ),
                ),
                _label('Full name'),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'e.g., Ana Reyes',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter your name'
                      : null,
                ),
                _label('Mobile number'),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(hintText: '09XX XXX XXXX'),
                  validator: (v) {
                    final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
                    return d.length < 10 ? 'Enter a valid mobile number' : null;
                  },
                ),
                _label('Email'),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(hintText: 'you@email.com'),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)
                        ? null
                        : 'Enter a valid email address';
                  },
                ),
                _label('Password'),
                TextFormField(
                  controller: _pass,
                  obscureText: _hide,
                  decoration: InputDecoration(
                    hintText: 'At least 8 characters',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _hide
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () => setState(() => _hide = !_hide),
                    ),
                  ),
                  validator: (v) =>
                      (v ?? '').length < 8 ? 'Use at least 8 characters' : null,
                ),
                if (auth.error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    auth.error!,
                    style: const TextStyle(color: AppColors.red, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: _agree,
                      activeColor: AppColors.ube,
                      onChanged: (v) => setState(() => _agree = v ?? false),
                    ),
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Text(
                          'I agree to the Terms of Use and have read the Privacy Notice (Data Privacy Act of 2012).',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                AppButton(
                  busy ? 'Creating…' : 'Create account',
                  onPressed: _agree && !busy ? _submit : null,
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: () => context.go('/login'),
                    child: const Text('Already have an account? Log in'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------- 04 Log in
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  bool get _ready => _email.text.trim().isNotEmpty && _pass.text.isNotEmpty;

  Future<void> _submit() async {
    final auth = context.read<AuthViewModel>();
    final ok = await auth.login(_email.text, _pass.text);
    if (ok && mounted) {
      context.go(auth.role == AccountRole.seller ? '/seller' : '/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.calamansi,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.calendar_month_outlined,
                  color: AppColors.ube,
                ),
              ),
              const SizedBox(height: 20),
              const ScreenTitle('Welcome back'),
              const SizedBox(height: 4),
              const Text(
                'Log in to reserve meals or manage your store.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 24),
              const Text(
                'Email',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'you@email.com'),
                onChanged: (_) {
                  if (auth.error != null) auth.clearError();
                  setState(() {});
                },
              ),
              const SizedBox(height: 14),
              const Text(
                'Password',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _pass,
                obscureText: _hide,
                decoration: InputDecoration(
                  hintText: 'Your password',
                  errorText: auth.error,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _hide
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
                onChanged: (_) {
                  if (auth.error != null) auth.clearError();
                  setState(() {});
                },
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.push('/forgot'),
                  child: const Text('Forgot password?'),
                ),
              ),
              const SizedBox(height: 16),
              AppButton(
                auth.busy ? 'Logging in…' : 'Log in',
                onPressed: _ready && !auth.busy ? _submit : null,
              ),
              const SizedBox(height: 10),
              Center(
                child: TextButton(
                  onPressed: () => context.go('/signup'),
                  child: const Text('New here? Create an account'),
                ),
              ),
              const SizedBox(height: 6),
              const Center(
                child: Text(
                  'Use the email and password you registered with.',
                  style: TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------- 05 Forgot password
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _sent = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    await context.read<AuthViewModel>().sendReset(_email.text);
    if (mounted) {
      setState(() {
        _busy = false;
        _sent = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleBack(fallback: '/login'),
              const SizedBox(height: 18),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.ubeLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.mail_outline, color: AppColors.ube),
              ),
              const SizedBox(height: 16),
              const ScreenTitle('Forgot your password?'),
              const SizedBox(height: 4),
              const Text(
                'No problem. Type your email and we will send you a link to make a new one.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 22),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'you@email.com'),
                onChanged: (_) => setState(() => _sent = false),
              ),
              if (_sent) ...[
                const SizedBox(height: 14),
                AppCard(
                  color: AppColors.greenSoft,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        color: AppColors.green,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Reset link sent to ${_email.text.trim()}.',
                          style: const TextStyle(
                            color: AppColors.green,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const Spacer(),
              AppButton(
                _busy ? 'Sending…' : 'Send reset link',
                onPressed: _email.text.contains('@') && !_busy ? _send : null,
              ),
              Center(
                child: TextButton(
                  onPressed: () => context.go('/login'),
                  child: const Text('Back to log in'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
