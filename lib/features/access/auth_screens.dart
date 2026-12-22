import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/services/supabase_service.dart';
import '../../core/state/models.dart';
import '../../core/state/zetrax_providers.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/widgets/animated_mint_backdrop.dart';
import '../../core/widgets/zetrax_controls.dart';
import '../../core/widgets/zetrax_glass.dart';

class _AuthScaffold extends ConsumerWidget {
  const _AuthScaffold({
    required this.child,
    this.showBack = true,
  });

  final Widget child;
  final bool showBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zc = context.zc;
    final reduceMotion = ref.watch(settingsProvider).reduceMotion;
    return Scaffold(
      backgroundColor: zc.background,
      body: AnimatedMintBackdrop(
        reduceMotion: reduceMotion,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: ZetraxSpace.s24,
                      vertical: 8,
                    ),
                    child: SizedBox(
                      height: 48,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (showBack && context.canPop())
                            InkWell(
                              onTap: () => context.pop(),
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 10,
                                ),
                                child: Text(
                                  '‹ Kembali',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: zc.primaryText,
                                  ),
                                ),
                              ),
                            )
                          else
                            const SizedBox(width: 72),
                          Row(
                            children: [
                              const ZetraxLogoMark(size: 20),
                              const SizedBox(width: 6),
                              Text(
                                'zetrax',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: zc.text,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        ZetraxSpace.s24,
                        8,
                        ZetraxSpace.s24,
                        ZetraxSpace.s24,
                      ),
                      child: child,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailCtrl = TextEditingController(text: 'alya@email.com');
  final _passCtrl = TextEditingController(text: 'ZetraxAman123');
  bool _obscure = true;
  bool _isLoading = false;
  String? _emailErr;
  String? _passErr;
  String? _authErr;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    setState(() {
      _emailErr = (!email.contains('@')) ? 'Masukkan alamat email yang valid.' : null;
      _passErr = pass.length < 8 ? 'Kata sandi minimal 8 karakter.' : null;
      _authErr = null;
    });
    if (_emailErr != null || _passErr != null) return;

    if (!SupabaseService.isInitialized) {
      ref.read(authProvider.notifier).loginSuccess();
      context.go('/');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await SupabaseService.signInWithPassword(email: email, password: pass);
      if (!mounted) return;
      ref.read(authProvider.notifier).loginSuccess(isSupabase: true);
      await ref.read(supabaseSyncProvider).syncFromCloud();
      if (!mounted) return;
      context.go('/');
    } catch (e) {
      if (!mounted) return;
      setState(() => _authErr = SupabaseService.friendlyError(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return _AuthScaffold(
      showBack: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SELAMAT DATANG KEMBALI',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: zc.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Senang bertemu\nlagi, Alya.',
            style: TextStyle(
              fontSize: 32,
              height: 40 / 32,
              fontWeight: FontWeight.w600,
              color: zc.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Masuk untuk melanjutkan langkah finansialmu bersama Zetrax.',
            style: TextStyle(fontSize: 16, height: 24 / 16, color: zc.muted),
          ),
          const SizedBox(height: 24),
          ZetraxInput(
            label: 'Email',
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            hintText: 'nama@email.com',
            errorText: _emailErr,
          ),
          const SizedBox(height: 16),
          ZetraxInput(
            label: 'Kata sandi',
            controller: _passCtrl,
            obscureText: _obscure,
            hintText: 'Minimal 8 karakter',
            errorText: _passErr,
            suffix: IconButton(
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(
                _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                color: zc.muted,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => context.push('/forgot-password'),
              child: Text(
                'Lupa kata sandi?',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: zc.primaryText,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_authErr != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: zc.expense.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: zc.expense.withValues(alpha: 0.4)),
              ),
              child: Text(
                _authErr!,
                style: TextStyle(fontSize: 13, color: zc.expenseText),
              ),
            ),
            const SizedBox(height: 16),
          ],
          ZetraxButton(
            label: 'Masuk',
            isLoading: _isLoading,
            onPressed: _isLoading ? null : _submit,
          ),
          const SizedBox(height: 12),
          ZetraxButton(
            label: 'Masuk Mode Demo (Offline)',
            emphasis: ZetraxButtonEmphasis.secondary,
            icon: Icons.bolt_rounded,
            onPressed: () {
              ref.read(authProvider.notifier).loginSuccess(isSupabase: false);
              context.go('/');
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ZetraxButton(
                  label: 'Apple',
                  emphasis: ZetraxButtonEmphasis.secondary,
                  icon: Icons.apple_rounded,
                  onPressed: () {
                    ref.read(authProvider.notifier).loginSuccess();
                    context.go('/');
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ZetraxButton(
                  label: 'Google',
                  emphasis: ZetraxButtonEmphasis.secondary,
                  icon: Icons.g_mobiledata_rounded,
                  onPressed: () {
                    ref.read(authProvider.notifier).loginSuccess();
                    context.go('/');
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: () => context.push('/register'),
              child: Text(
                'Belum punya akun? Daftar',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: zc.primaryText,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _agreeTerms = true;
  bool _obscure = true;
  bool _isLoading = false;
  String? _nameErr;
  String? _emailErr;
  String? _passErr;
  String? _authErr;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  double get _strength {
    final p = _passCtrl.text;
    if (p.isEmpty) return 0;
    double score = 0.25;
    if (p.length >= 8) score += 0.25;
    if (RegExp(r'[A-Z]').hasMatch(p)) score += 0.25;
    if (RegExp(r'[0-9!@#\$%^&*]').hasMatch(p)) score += 0.25;
    return score.clamp(0, 1);
  }

  String get _strengthLabel {
    final s = _strength;
    if (s == 0) return 'Minimal 8 karakter';
    if (s <= 0.4) return 'Lemah';
    if (s <= 0.75) return 'Sedang';
    return 'Kuat';
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    setState(() {
      _nameErr = name.isEmpty ? 'Nama lengkap wajib diisi.' : null;
      _emailErr = !email.contains('@') ? 'Format email belum valid.' : null;
      _passErr = pass.length < 8 ? 'Kata sandi minimal 8 karakter.' : null;
      _authErr = null;
    });
    if (_nameErr != null || _emailErr != null || _passErr != null || !_agreeTerms) {
      return;
    }
    ref.read(profileProvider.notifier).update(
          (p) => p.copyWith(displayName: name, email: email),
        );

    if (!SupabaseService.isInitialized) {
      context.push('/otp?mode=signup&email=${Uri.encodeComponent(email)}');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final res = await SupabaseService.signUp(
        email: email,
        password: pass,
        displayName: name,
      );
      if (!mounted) return;
      if (res.session != null) {
        ref
            .read(authProvider.notifier)
            .loginSuccess(requireSetup: true, isSupabase: true);
        await ref.read(supabaseSyncProvider).syncFromCloud();
        if (!mounted) return;
        context.go('/initial-setup');
      } else {
        context.push('/otp?mode=signup&email=${Uri.encodeComponent(email)}');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _authErr = SupabaseService.friendlyError(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final s = _strength;
    final strengthColor = s >= 0.8
        ? zc.income
        : s >= 0.5
            ? zc.warning
            : zc.expense;

    return _AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'BUAT AKUN BARU',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: zc.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Mulai langkah\nfinansial yang rapi.',
            style: TextStyle(
              fontSize: 32,
              height: 40 / 32,
              fontWeight: FontWeight.w600,
              color: zc.text,
            ),
          ),
          const SizedBox(height: 24),
          ZetraxInput(
            label: 'Nama lengkap',
            controller: _nameCtrl,
            hintText: 'Contoh: Raka Pratama',
            errorText: _nameErr,
          ),
          const SizedBox(height: 16),
          ZetraxInput(
            label: 'Email',
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            hintText: 'nama@email.com',
            errorText: _emailErr,
          ),
          const SizedBox(height: 16),
          ZetraxInput(
            label: 'Kata sandi',
            controller: _passCtrl,
            obscureText: _obscure,
            hintText: 'Minimal 8 karakter',
            errorText: _passErr,
            onChanged: (_) => setState(() {}),
            suffix: IconButton(
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(
                _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                color: zc.muted,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(ZetraxRadius.pill),
                  child: LinearProgressIndicator(
                    value: s,
                    minHeight: 6,
                    backgroundColor: zc.raised,
                    valueColor: AlwaysStoppedAnimation(strengthColor),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _strengthLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: s == 0 ? zc.muted : strengthColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          CheckboxListTile(
            value: _agreeTerms,
            onChanged: (v) => setState(() => _agreeTerms = v ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: zc.primary,
            title: Text(
              'Saya menyetujui Syarat Layanan & Kebijakan Privasi Zetrax.',
              style: TextStyle(fontSize: 13, color: zc.muted),
            ),
          ),
          if (_authErr != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: zc.expense.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: zc.expense.withValues(alpha: 0.4)),
              ),
              child: Text(
                _authErr!,
                style: TextStyle(fontSize: 13, color: zc.expenseText),
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 4),
          ZetraxButton(
            label: 'Daftar',
            isLoading: _isLoading,
            onPressed: (_agreeTerms && !_isLoading) ? _submit : null,
          ),
        ],
      ),
    );
  }
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController(text: 'alya@email.com');
  String? _err;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _emailCtrl.text.trim();
    if (!email.contains('@')) {
      setState(() => _err = 'Masukkan email yang valid.');
      return;
    }
    if (!SupabaseService.isInitialized) {
      context.push('/otp?mode=recovery&email=${Uri.encodeComponent(email)}');
      return;
    }
    setState(() {
      _err = null;
      _isLoading = true;
    });
    try {
      await SupabaseService.resetPasswordForEmail(email);
      if (!mounted) return;
      context.push('/otp?mode=recovery&email=${Uri.encodeComponent(email)}');
    } catch (e) {
      if (!mounted) return;
      setState(() => _err = SupabaseService.friendlyError(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return _AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PEMULIHAN AKUN',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: zc.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Lupa kata\nsandi?',
            style: TextStyle(
              fontSize: 32,
              height: 40 / 32,
              fontWeight: FontWeight.w600,
              color: zc.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Kami akan mengirim kode verifikasi 6 digit ke email terdaftar.',
            style: TextStyle(fontSize: 16, height: 24 / 16, color: zc.muted),
          ),
          const SizedBox(height: 24),
          ZetraxInput(
            label: 'Email',
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            errorText: _err,
          ),
          const SizedBox(height: 24),
          ZetraxButton(
            label: 'Kirim kode verifikasi',
            isLoading: _isLoading,
            onPressed: _isLoading ? null : _send,
          ),
        ],
      ),
    );
  }
}

class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({
    super.key,
    required this.mode,
    required this.email,
  });

  final String mode;
  final String email;

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState
    extends ConsumerState<OtpVerificationScreen> {
  final _otpCtrl = TextEditingController(
    text: SupabaseService.isInitialized ? '' : '482910',
  );
  int _secondsLeft = 45;
  bool _resentNotice = false;
  bool _isLoading = false;
  String? _otpErr;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = 45);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    final isRecovery = widget.mode == 'recovery';
    final code = _otpCtrl.text.padRight(6, '•');

    return _AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isRecovery ? 'VERIFIKASI PEMULIHAN' : 'VERIFIKASI EMAIL',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: zc.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Masukkan kode\n6 digit.',
            style: TextStyle(
              fontSize: 32,
              height: 40 / 32,
              fontWeight: FontWeight.w600,
              color: zc.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Kode dikirim ke ${widget.email}',
            style: TextStyle(fontSize: 16, color: zc.muted),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(6, (i) {
              final ch = code[i];
              final filled = ch != '•';
              return Container(
                width: 48,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: zc.surface,
                  borderRadius: BorderRadius.circular(ZetraxRadius.button),
                  border: Border.all(
                    color: filled ? zc.primary : zc.border,
                    width: filled ? 1.5 : 1,
                  ),
                ),
                child: Text(
                  ch,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: filled ? zc.text : zc.muted,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          ZetraxInput(
            label: 'Kode OTP',
            controller: _otpCtrl,
            keyboardType: TextInputType.number,
            hintText: '6 digit',
            onChanged: (_) => setState(() {}),
          ),
          if (_resentNotice) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: zc.tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Kode baru telah dikirim ulang ke ${widget.email}.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: zc.primaryText,
                ),
              ),
            ),
          ],
          if (_otpErr != null) ...[
            const SizedBox(height: 12),
            Text(
              _otpErr!,
              style: TextStyle(fontSize: 13, color: zc.expenseText),
            ),
          ],
          const SizedBox(height: 24),
          ZetraxButton(
            label: 'Verifikasi',
            isLoading: _isLoading,
            onPressed: (!_isLoading && _otpCtrl.text.trim().length == 6)
                ? () async {
                    final isRecovery = widget.mode == 'recovery';
                    if (!SupabaseService.isInitialized) {
                      if (isRecovery) {
                        context.push('/new-password');
                      } else {
                        ref
                            .read(authProvider.notifier)
                            .loginSuccess(requireSetup: true);
                        context.go('/initial-setup');
                      }
                      return;
                    }
                    setState(() {
                      _otpErr = null;
                      _isLoading = true;
                    });
                    try {
                      await SupabaseService.verifyOtp(
                        email: widget.email,
                        token: _otpCtrl.text.trim(),
                        type: isRecovery ? OtpType.recovery : OtpType.signup,
                      );
                      if (!context.mounted) return;
                      if (isRecovery) {
                        context.push('/new-password');
                      } else {
                        ref
                            .read(authProvider.notifier)
                            .loginSuccess(requireSetup: true, isSupabase: true);
                        await ref.read(supabaseSyncProvider).syncFromCloud();
                        if (!context.mounted) return;
                        context.go('/initial-setup');
                      }
                    } catch (e) {
                      if (!mounted) return;
                      setState(() => _otpErr = SupabaseService.friendlyError(e));
                    } finally {
                      if (mounted) setState(() => _isLoading = false);
                    }
                  }
                : null,
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: _secondsLeft == 0
                  ? () async {
                      if (SupabaseService.isInitialized &&
                          widget.mode != 'recovery') {
                        try {
                          await SupabaseService.resendSignupOtp(widget.email);
                        } catch (_) {}
                      }
                      if (!mounted) return;
                      setState(() => _resentNotice = true);
                      _startTimer();
                    }
                  : null,
              child: Text(
                _secondsLeft > 0
                    ? 'Kirim ulang kode dalam ${_secondsLeft}d'
                    : 'Kirim ulang kode',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _secondsLeft == 0 ? zc.primaryText : zc.muted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  String? _err;

  @override
  void dispose() {
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return _AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'KATA SANDI BARU',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: zc.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Buat kata sandi\nyang kuat.',
            style: TextStyle(
              fontSize: 32,
              height: 40 / 32,
              fontWeight: FontWeight.w600,
              color: zc.text,
            ),
          ),
          const SizedBox(height: 24),
          ZetraxInput(
            label: 'Kata sandi baru',
            controller: _passCtrl,
            obscureText: true,
            hintText: 'Minimal 8 karakter',
          ),
          const SizedBox(height: 16),
          ZetraxInput(
            label: 'Ulangi kata sandi',
            controller: _confirmCtrl,
            obscureText: true,
            errorText: _err,
          ),
          const SizedBox(height: 24),
          ZetraxButton(
            label: 'Simpan & masuk',
            onPressed: () async {
              if (_passCtrl.text.length < 8) {
                setState(() => _err = 'Minimal 8 karakter.');
                return;
              }
              if (_passCtrl.text != _confirmCtrl.text) {
                setState(() => _err = 'Konfirmasi kata sandi tidak cocok.');
                return;
              }
              if (SupabaseService.isInitialized) {
                try {
                  await SupabaseService.updatePassword(_passCtrl.text);
                  if (!context.mounted) return;
                  ref.read(authProvider.notifier).loginSuccess(isSupabase: true);
                  await ref.read(supabaseSyncProvider).syncFromCloud();
                  if (!context.mounted) return;
                  context.go('/');
                  return;
                } catch (e) {
                  if (!mounted) return;
                  setState(() => _err = SupabaseService.friendlyError(e));
                  return;
                }
              }
              ref.read(authProvider.notifier).loginSuccess();
              context.go('/');
            },
          ),
        ],
      ),
    );
  }
}

class BiometricLockScreen extends ConsumerWidget {
  const BiometricLockScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zc = context.zc;
    final reduceMotion = ref.watch(settingsProvider).reduceMotion;
    return Scaffold(
      backgroundColor: zc.background,
      body: AnimatedMintBackdrop(
        reduceMotion: reduceMotion,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Padding(
                padding: const EdgeInsets.all(ZetraxSpace.s24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ZetraxGlassSurface(
                      padding: const EdgeInsets.all(ZetraxSpace.s24),
                      child: Column(
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: zc.tint,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.fingerprint_rounded,
                              size: 40,
                              color: zc.primaryText,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Zetrax Terkunci',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                              color: zc.text,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Verifikasi Face ID atau sidik jari untuk membuka data keuanganmu.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16, color: zc.muted),
                          ),
                          const SizedBox(height: 24),
                          ZetraxButton(
                            label: 'Buka dengan Biometrik',
                            icon: Icons.lock_open_rounded,
                            onPressed: () {
                              ref.read(authProvider.notifier).unlockBiometric();
                              context.go('/');
                            },
                          ),
                          const SizedBox(height: 12),
                          ZetraxButton(
                            label: 'Masuk dengan kata sandi',
                            emphasis: ZetraxButtonEmphasis.secondary,
                            onPressed: () => context.go('/login'),
                          ),
                        ],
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
}

class InitialSetupScreen extends ConsumerStatefulWidget {
  const InitialSetupScreen({super.key});

  @override
  ConsumerState<InitialSetupScreen> createState() => _InitialSetupScreenState();
}

class _InitialSetupScreenState extends ConsumerState<InitialSetupScreen> {
  String _currency = 'IDR';
  final _walletNameCtrl = TextEditingController(text: 'Dompet Utama');
  final _balanceCtrl = TextEditingController(text: '1500000');
  WalletType _type = WalletType.bank;

  @override
  void dispose() {
    _walletNameCtrl.dispose();
    _balanceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return _AuthScaffold(
      showBack: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PENGATURAN AWAL',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: zc.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Siapkan dompet\npertamamu.',
            style: TextStyle(
              fontSize: 32,
              height: 40 / 32,
              fontWeight: FontWeight.w600,
              color: zc.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pilih mata uang utama dan tambahkan satu dompet untuk mulai mencatat.',
            style: TextStyle(fontSize: 16, color: zc.muted),
          ),
          const SizedBox(height: 24),
          Text(
            'Mata uang utama',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: zc.text,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['IDR', 'USD', 'SGD', 'MYR'].map((c) {
              return ZetraxChip(
                label: c,
                selected: _currency == c,
                onTap: () => setState(() => _currency = c),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          ZetraxInput(
            label: 'Nama dompet pertama',
            controller: _walletNameCtrl,
            hintText: 'BCA / GoPay / Tunai',
          ),
          const SizedBox(height: 16),
          Text(
            'Jenis dompet',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: zc.text,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [WalletType.bank, WalletType.ewallet, WalletType.cash]
                .map((t) => ZetraxChip(
                      label: t.label,
                      selected: _type == t,
                      onTap: () => setState(() => _type = t),
                    ))
                .toList(),
          ),
          const SizedBox(height: 16),
          ZetraxInput(
            label: 'Saldo awal',
            controller: _balanceCtrl,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 24),
          ZetraxButton(
            label: 'Masuk ke Beranda',
            onPressed: () {
              ref.read(settingsProvider.notifier).update(
                    (s) => s.copyWith(primaryCurrency: _currency),
                  );
              final name = _walletNameCtrl.text.trim();
              final bal = int.tryParse(
                    _balanceCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                  ) ??
                  0;
              if (name.isNotEmpty) {
                ref.read(walletsProvider.notifier).addWallet(
                      Wallet(
                        id: SupabaseService.newUuid(),
                        name: name,
                        type: _type,
                        subtitle: '${_type.label} · Utama',
                        balance: bal,
                        colorValue: 0xFF16A34A,
                        iconCodePoint: Icons.account_balance_wallet_rounded.codePoint,
                        isPrimary: true,
                        currency: _currency,
                      ),
                    );
              }
              ref.read(authProvider.notifier).completeInitialSetup();
              context.go('/');
            },
          ),
        ],
      ),
    );
  }
}
