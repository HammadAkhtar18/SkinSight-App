import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'design.dart';

class SkinLogo extends StatelessWidget {
  final double size;
  final bool inverse;
  const SkinLogo({super.key, this.size = 56, this.inverse = false});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: inverse ? paper : teal,
      borderRadius: BorderRadius.circular(size * .27),
    ),
    child: Center(
      child: LensMark(size: size * .61, color: inverse ? teal : Colors.white),
    ),
  );
}

class LaunchFlow extends StatefulWidget {
  final AssessmentApi api;
  final Widget Function(AccountSession? account, VoidCallback exit) homeBuilder;
  const LaunchFlow({super.key, required this.api, required this.homeBuilder});
  @override
  State<LaunchFlow> createState() => _LaunchFlowState();
}

class _LaunchFlowState extends State<LaunchFlow> {
  int stage = 0;
  AccountSession? account;
  void home(AccountSession? a) => setState(() {
    account = a;
    stage = 2;
  });
  Future<void> exit() async {
    final api = widget.api;
    if (api is AccountApi) await (api as AccountApi).signOut();
    if (mounted) {
      setState(() {
        account = null;
        stage = 1;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 320),
    transitionBuilder: (child, a) => FadeTransition(opacity: a, child: child),
    child: switch (stage) {
      0 => SplashPage(
        key: const ValueKey('splash'),
        onDone: () {
          if (!mounted || stage != 0) return;
          final api = widget.api;
          final restored = api is AccountApi
              ? (api as AccountApi).account
              : null;
          if (restored != null) {
            home(restored);
          } else {
            setState(() => stage = 1);
          }
        },
      ),
      1 => AuthPage(
        key: const ValueKey('auth'),
        api: widget.api,
        onSuccess: home,
        onGuest: () => home(null),
      ),
      _ => KeyedSubtree(
        key: ValueKey('home-${account?.email ?? 'guest'}'),
        child: widget.homeBuilder(account, exit),
      ),
    },
  );
}

class SplashPage extends StatelessWidget {
  final VoidCallback onDone;
  const SplashPage({super.key, required this.onDone});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: ink,
    body: Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [ink, const Color(0xff263d77), ink],
            ),
          ),
        ),
        SafeArea(
          child: Column(
            children: [
              const Spacer(),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: .84, end: 1),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 1000),
                curve: Curves.easeOutCubic,
                onEnd: onDone,
                builder: (_, v, child) =>
                    Transform.scale(scale: v, child: child),
                child: const SkinLogo(size: 100, inverse: true),
              ),
              const SizedBox(height: 22),
              const Text(
                'skinsight.',
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 48,
                  letterSpacing: -2,
                  color: Colors.white,
                ),
              ),
              const Text(
                'ARTIFICIAL INTELLIGENCE · RESEARCH',
                style: TextStyle(
                  color: lime,
                  letterSpacing: 1.8,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              const Text(
                'A clearer picture of skin health.',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 11),
              const SizedBox(
                width: 110,
                child: LinearProgressIndicator(
                  color: lime,
                  backgroundColor: Color(0xff40547d),
                  minHeight: 3,
                ),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ],
    ),
  );
}

class AuthPage extends StatefulWidget {
  final AssessmentApi api;
  final ValueChanged<AccountSession> onSuccess;
  final VoidCallback onGuest;
  const AuthPage({
    super.key,
    required this.api,
    required this.onSuccess,
    required this.onGuest,
  });
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController();
  bool signup = false, hide = true, busy = false;
  String? failure;
  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  void switchMode(bool value) {
    if (busy) return;
    setState(() {
      signup = value;
      failure = null;
      confirm.clear();
    });
  }

  Future<void> submit() async {
    if (busy || form.currentState?.validate() != true) return;
    final api = widget.api;
    if (api is! AccountApi) {
      setState(() => failure = 'Account service unavailable.');
      return;
    }
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      final session = await (api as AccountApi).authenticate(
        email: email.text.trim(),
        password: password.text,
        name: signup ? name.text.trim() : null,
      );
      password.clear();
      confirm.clear();
      if (mounted) widget.onSuccess(session);
    } catch (e) {
      if (mounted) {
        setState(
          () => failure = e is ApiException ? e.message : 'Could not connect to Firebase Authentication. Check your connection and Firebase setup.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> sendReset() async {
    final api = widget.api;
    final address = email.text.trim();
    if (api is! HttpAssessmentApi || busy) return;
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(address)) {
      setState(
        () => failure = 'Enter your email address to reset your password.',
      );
      return;
    }
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      await api.resetPassword(address);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'If an account exists, Firebase will send a password reset email.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => failure = e is ApiException
              ? e.message
              : 'Password reset is temporarily unavailable.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: canvas,
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 850;
          final hero = Surface(
            color: wide ? ink : paper,
            padding: EdgeInsets.all(wide ? 30 : 16),
            radius: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const SkinLogo(size: 40),
                    const SizedBox(width: 11),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'skinsight.',
                          style: TextStyle(
                            color: wide ? Colors.white : ink,
                            fontSize: 25,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -1.05,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Pill(
                      'Academic',
                      color: wide ? const Color(0xff314775) : mist,
                      fg: wide ? lime : teal,
                    ),
                  ],
                ),
                if (wide) ...[
                  const SizedBox(height: 85),
                  const Icon(
                    Icons.center_focus_strong_outlined,
                    color: lime,
                    size: 76,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'A workspace for skin-image research.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 37,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.1,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 13),
                  const Text(
                    'Capture, verify and review results responsibly.',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  const SizedBox(height: 60),
                ],
              ],
            ),
          );
          final fields = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Your account', style: eyebrow),
              const SizedBox(height: 9),
              Text(
                signup ? 'Create your account' : 'Welcome back',
                style: const TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 31,
                  fontWeight: FontWeight.w700,
                  height: 1.12,
                  color: ink,
                  letterSpacing: -1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                signup
                    ? 'Create an academic account using Firebase.'
                    : 'Sign in to access experimental model comparisons.',
                style: const TextStyle(color: muted),
              ),
              if (widget.api is HttpAssessmentApi &&
                  !(widget.api as HttpAssessmentApi).firebaseReady) ...[
                const SizedBox(height: 12),
                const Surface(
                  color: sand,
                  border: false,
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Firebase setup is required before account sign-in. Guest mode is available.',
                    style: TextStyle(color: warning, fontSize: 12),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xffe9edf5),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  children: [
                    for (final mode in [false, true])
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: signup == mode,
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: busy ? null : () => switchMode(mode),
                              borderRadius: BorderRadius.circular(12),
                              child: AnimatedContainer(
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: signup == mode
                                      ? paper
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  border: signup == mode
                                      ? Border.all(color: line)
                                      : Border.all(color: Colors.transparent),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  mode ? 'Sign up' : 'Log in',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: signup == mode ? teal : muted,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 15),
              Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (signup) ...[
                      TextFormField(
                        controller: name,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Full name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) => v == null || v.trim().length < 2
                            ? 'Enter your name'
                            : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: email,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Email address',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                      validator: (v) =>
                          v == null ||
                              !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                  .hasMatch(v.trim())
                          ? 'Enter a valid email'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: password,
                      onChanged: (_) => setState(() {}),
                      autofillHints: [
                        signup
                            ? AutofillHints.newPassword
                            : AutofillHints.password,
                      ],
                      textInputAction: signup
                          ? TextInputAction.next
                          : TextInputAction.done,
                      onFieldSubmitted: (_) {
                        if (!signup) submit();
                      },
                      obscureText: hide,
                      enableSuggestions: false,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: hide ? 'Show password' : 'Hide password',
                          onPressed: () => setState(() => hide = !hide),
                          icon: Icon(
                            hide
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (v) => v == null || v.isEmpty
                          ? 'Enter a password'
                          : signup && v.length < 12
                          ? 'Use at least 12 characters'
                          : null,
                    ),
                    if (signup) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            password.text.length >= 12
                                ? Icons.check_circle_outline
                                : Icons.info_outline,
                            color: password.text.length >= 12 ? teal : muted,
                            size: 15,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'At least 12 characters',
                              style: TextStyle(
                                fontSize: 11,
                                color: password.text.length >= 12
                                    ? teal
                                    : muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: confirm,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.newPassword],
                        onFieldSubmitted: (_) => submit(),
                        obscureText: hide,
                        enableSuggestions: false,
                        decoration: const InputDecoration(
                          labelText: 'Confirm password',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        validator: (v) => v != password.text
                            ? 'Passwords do not match'
                            : null,
                      ),
                    ],
                    if (!signup &&
                        widget.api is HttpAssessmentApi &&
                        (widget.api as HttpAssessmentApi).firebaseReady)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: busy ? null : sendReset,
                          child: const Text('Forgot password?'),
                        ),
                      ),
                    const SizedBox(height: 15),
                    if (failure != null) ...[
                      Surface(
                        color: const Color(0xfffce8e6),
                        border: false,
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          failure!,
                          style: const TextStyle(color: Color(0xff8e3028)),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: teal,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: busy ? null : submit,
                      icon: busy
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.arrow_forward_rounded),
                      label: Text(
                        busy
                            ? 'Connecting…'
                            : signup
                            ? 'Create account'
                            : 'Continue',
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: busy ? null : widget.onGuest,
                      child: const Text('Continue as guest'),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Accounts are managed by Firebase. Guest mode supports image-quality checks. Experimental results are for academic datasets, not medical assessment.',
                      style: TextStyle(color: muted, fontSize: 11, height: 1.5),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          );
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1060),
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: hero),
                          const SizedBox(width: 32),
                          Expanded(child: Surface(child: fields)),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [hero, const SizedBox(height: 19), fields],
                      ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
