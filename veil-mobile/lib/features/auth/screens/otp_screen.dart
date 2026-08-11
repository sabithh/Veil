// Veil OTP Screen — 6-digit code entry for signup and password recovery

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class OtpScreen extends StatefulWidget {
  final String email;
  final String otpType; // 'signup' | 'recovery'
  final VoidCallback onBackToLogin;

  const OtpScreen({
    super.key,
    required this.email,
    required this.otpType,
    required this.onBackToLogin,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  static const _resendCooldown = 60;
  int _secondsLeft = _resendCooldown;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
    // Auto-focus first cell
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNodes[0].requestFocus();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = _resendCooldown);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        if (_secondsLeft > 0) {
          _secondsLeft--;
        } else {
          t.cancel();
        }
      });
    });
  }

  String get _otp => _controllers.map((c) => c.text).join();

  void _submit() {
    final code = _otp;
    if (code.length != 6) return;
    context.read<AuthBloc>().add(AuthOtpVerifyRequested(
          email: widget.email,
          token: code,
          otpType: widget.otpType,
        ));
  }

  void _resend() {
    if (_secondsLeft > 0) return;

    if (widget.otpType == 'recovery') {
      context
          .read<AuthBloc>()
          .add(AuthForgotPasswordRequested(email: widget.email));
    } else {
      // For signup resend, go back so the user can re-register.
      // (Supabase resends on signUp duplicate — just trigger the bloc.)
      widget.onBackToLogin();
    }
    _startTimer();
  }

  void _onCellChanged(String value, int index) {
    if (value.length > 1) {
      // Handle paste: distribute digits across cells.
      final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
      for (int i = 0; i < 6 && i < digits.length; i++) {
        _controllers[i].text = digits[i];
      }
      final next = (digits.length - 1).clamp(0, 5);
      _focusNodes[next].requestFocus();
      setState(() {});
      return;
    }

    if (value.isNotEmpty && index < 5) {
      _focusNodes[index + 1].requestFocus();
    }

    setState(() {});

    if (_otp.length == 6) _submit();
  }

  void _onKeyEvent(KeyEvent event, int index) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _focusNodes[index - 1].requestFocus();
      _controllers[index - 1].clear();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRecovery = widget.otpType == 'recovery';

    return Scaffold(
      backgroundColor: VeilColors.background,
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            for (final c in _controllers) { c.clear(); }
            _focusNodes[0].requestFocus();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: VeilColors.danger, behavior: SnackBarBehavior.floating),
            );
          } else if (state is AuthOtpPending && state.error != null) {
            for (final c in _controllers) { c.clear(); }
            _focusNodes[0].requestFocus();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.error!), backgroundColor: VeilColors.danger, behavior: SnackBarBehavior.floating),
            );
          }
        },
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 48),

                      // ─── Wordmark ───────────────────────────────────────────────
                      Text('veil', style: VeilTypography.wordmark)
                          .animate()
                          .fadeIn(duration: 500.ms),

                      const SizedBox(height: 48),

                      // ─── Icon ───────────────────────────────────────────────────
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: VeilColors.purpleFaint,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: VeilColors.purple.withValues(alpha: 0.3)),
                        ),
                        child: const Icon(
                          Icons.pin_outlined,
                          color: VeilColors.purple,
                          size: 32,
                        ),
                      ).animate(delay: 100.ms).fadeIn().scale(begin: const Offset(0.8, 0.8)),

                      const SizedBox(height: 28),

                      // ─── Heading ────────────────────────────────────────────────
                      Text(
                        isRecovery ? 'Reset your password.' : 'Verify your email.',
                        style: VeilTypography.displayMedium,
                      ).animate(delay: 150.ms).fadeIn().slideY(begin: 0.1),

                      const SizedBox(height: 12),

                      RichText(
                        text: TextSpan(
                          style: VeilTypography.bodyMedium,
                          children: [
                            const TextSpan(text: 'We sent a 6-digit code to '),
                            TextSpan(
                              text: widget.email,
                              style: VeilTypography.bodyMedium.copyWith(
                                color: VeilColors.purple,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const TextSpan(text: '.'),
                          ],
                        ),
                      ).animate(delay: 200.ms).fadeIn(),

                      const SizedBox(height: 40),

                      // ─── OTP Cells ──────────────────────────────────────────────
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(6, (i) => Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: i == 5 ? 0 : 8),
                            child: _OtpCell(
                              controller: _controllers[i],
                              focusNode: _focusNodes[i],
                              onChanged: (v) => _onCellChanged(v, i),
                              onKeyEvent: (e) => _onKeyEvent(e, i),
                            ),
                          ),
                        )),
                      ).animate(delay: 250.ms).fadeIn().slideY(begin: 0.1),

                      const SizedBox(height: 32),

                      // ─── Submit ─────────────────────────────────────────────────
                      BlocBuilder<AuthBloc, AuthState>(
                        builder: (context, state) {
                          final isLoading = state is AuthLoading;
                          final isFilled = _otp.length == 6;
                          return SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: (isLoading || !isFilled) ? null : _submit,
                              child: isLoading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      isRecovery ? 'Verify code' : 'Confirm account',
                                      style: VeilTypography.labelLarge,
                                    ),
                            ),
                          );
                        },
                      ).animate(delay: 300.ms).fadeIn(),

                      const SizedBox(height: 24),

                      // ─── Resend ─────────────────────────────────────────────────
                      Center(
                        child: _secondsLeft > 0
                            ? Text(
                                'Resend code in ${_secondsLeft}s',
                                style: VeilTypography.bodySmall.copyWith(
                                  color: VeilColors.textMuted,
                                ),
                              )
                            : TextButton(
                                onPressed: _resend,
                                child: Text(
                                  "Didn't receive it? Resend code",
                                  style: VeilTypography.bodySmall.copyWith(
                                    color: VeilColors.purple,
                                  ),
                                ),
                              ),
                      ).animate(delay: 350.ms).fadeIn(),

                      const Spacer(),

                      // ─── Back to login ──────────────────────────────────────────
                      if (!isRecovery)
                        Center(
                          child: TextButton(
                            onPressed: widget.onBackToLogin,
                            child: RichText(
                              text: TextSpan(
                                text: 'Wrong email? ',
                                style: VeilTypography.bodySmall,
                                children: [
                                  TextSpan(
                                    text: 'Back to sign in',
                                    style: VeilTypography.bodySmall.copyWith(
                                      color: VeilColors.purple,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ).animate(delay: 400.ms).fadeIn(),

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

// ─── Single OTP digit cell ────────────────────────────────────────────────────

class _OtpCell extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<KeyEvent> onKeyEvent;

  const _OtpCell({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onKeyEvent,
  });

  @override
  Widget build(BuildContext context) {
    final isFilled = controller.text.isNotEmpty;
    return SizedBox(
      height: 56,
      child: KeyboardListener(
        focusNode: FocusNode(skipTraversal: true),
        onKeyEvent: onKeyEvent,
        child: TextFormField(
          controller: controller,
          focusNode: focusNode,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6), // allow paste up to 6 chars
          ],
          style: VeilTypography.headlineLarge.copyWith(
            color: VeilColors.textPrimary,
            letterSpacing: 0,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: isFilled
                ? VeilColors.purple.withValues(alpha: 0.1)
                : VeilColors.surface,
            contentPadding: EdgeInsets.zero,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: isFilled
                    ? VeilColors.purple.withValues(alpha: 0.6)
                    : VeilColors.surfaceBorder,
                width: isFilled ? 1.5 : 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: VeilColors.purple, width: 2),
            ),
          ),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
