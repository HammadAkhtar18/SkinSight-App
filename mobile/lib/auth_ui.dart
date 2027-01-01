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
      color: inverse ? lime : ink,
      borderRadius: BorderRadius.circular(size * .27),
    ),
    child: Icon(
      Icons.center_focus_strong_rounded,
      size: size * .65,
      color: inverse ? ink : lime,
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
          if (mounted && stage == 0) setState(() => stage = 1);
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
        const Opacity(opacity: .5, child: ScanArtwork()),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                ink.withValues(alpha: .92),
                ink.withValues(alpha: .45),
                ink,
              ],
            ),
          ),
        ),
        SafeArea(
          child: Column(
            children: [
              const Spacer(),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: .84, end: 1),
                duration: const Duration(milliseconds: 1000),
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
                  fontFamily: 'Fraunces',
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
                  backgroundColor: Color(0xff345247),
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
          () => failure = e is ApiException ? e.message : 'Cannot connect to the local account service. Check the backend.',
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
          final hero = ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Container(
              height: wide ? 560 : 220,
              color: ink,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ScanArtwork(),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomLeft,
                        end: Alignment.topRight,
                        colors: [
                          ink.withValues(alpha: .96),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        const SkinLogo(size: 43, inverse: true),
                        const SizedBox(height: 10),
                        Text(
                          'A clearer picture.',
                          style: TextStyle(
                            fontFamily: 'Fraunces',
                            color: Colors.white,
                            fontSize: wide ? 44 : 30,
                            height: 1.03,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Skin-health research, made approachable.',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
          final fields = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('YOUR RESEARCH WORKSPACE', style: eyebrow),
              const SizedBox(height: 9),
              Text(
                signup ? 'Create your account' : 'Welcome back',
                style: const TextStyle(
                  fontFamily: 'Fraunces',
                  fontSize: 33,
                  height: 1.08,
                  color: ink,
                  letterSpacing: -1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                signup
                    ? 'Create a local academic account.'
                    : 'Sign in to access experimental model comparisons.',
                style: const TextStyle(color: muted),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: signup ? paper : ink,
                        foregroundColor: signup ? ink : Colors.white,
                      ),
                      onPressed: () => switchMode(false),
                      child: const Text('Log in'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: signup ? ink : paper,
                        foregroundColor: signup ? Colors.white : ink,
                      ),
                      onPressed: () => switchMode(true),
                      child: const Text('Sign up'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (signup) ...[
                      TextFormField(
                        controller: name,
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
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: confirm,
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
                      'Local prototype accounts only. Guest mode supports image-quality checks. Experimental results are for academic datasets, not medical assessment.',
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
                        children: [hero, const SizedBox(height: 24), fields],
                      ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
