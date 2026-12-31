import 'package:material_ui/material_ui.dart';
import '../models/user_account.dart';
import '../services/auth_service.dart';
import '../theme/hearth_theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.authService,
    required this.onAuthenticated,
    this.pendingInviteCode,
  });

  final AuthService authService;
  final ValueChanged<UserAccount> onAuthenticated;
  final String? pendingInviteCode;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    final result = _isSignUp
        ? await widget.authService.signUpWithEmail(
            displayName: _nameCtrl.text,
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
          )
        : await widget.authService.signInWithEmail(
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
          );

    if (!mounted) return;
    setState(() => _busy = false);

    if (result.success && result.user != null) {
      widget.onAuthenticated(result.user!);
    } else {
      setState(() => _error = result.errorMessage ?? 'Unable to continue.');
    }
  }

  Future<void> _handleSocialSignIn(AuthProviderType provider) async {
    if (widget.authService.isCloudConnected) {
      setState(() {
        _busy = true;
        _error = null;
      });
      final result = provider == AuthProviderType.apple
          ? await widget.authService.signInWithApple()
          : await widget.authService.signInWithGoogle();
      if (!mounted) return;
      setState(() => _busy = false);
      if (result.success && result.user != null) {
        widget.onAuthenticated(result.user!);
      } else {
        setState(() => _error = result.errorMessage);
      }
      return;
    }

    // Cloud OAuth keys aren't connected yet — show an honest preview modal so
    // the user can test isolated multi-account + invite-code flows right now.
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    String? modalError;

    final user = await showDialog<UserAccount>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: Row(
            children: [
              Icon(
                provider == AuthProviderType.apple
                    ? Icons.apple_rounded
                    : Icons.g_mobiledata_rounded,
                size: 26,
                color: HearthColors.espresso,
              ),
              const SizedBox(width: 8),
              Flexible(child: Text('Continue with ${provider.label}')),
            ],
          ),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: HearthColors.goldTint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: HearthColors.antiqueGold.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Text(
                      'Cloud OAuth keys are not connected yet. Enter a name and email to test this sign-in option locally on this device.',
                      style: TextStyle(fontSize: 12.5, height: 1.4, color: Color(0xFF5D4316)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Your Name',
                      hintText: 'e.g., Maya Chen',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: '${provider.label} Email',
                      hintText: provider == AuthProviderType.apple
                          ? 'you@icloud.com'
                          : 'you@gmail.com',
                    ),
                  ),
                  if (modalError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      modalError!,
                      style: const TextStyle(fontSize: 12.5, color: HearthColors.errorRed),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final result = provider == AuthProviderType.apple
                    ? await widget.authService.signInWithApple(
                        previewEmail: emailCtrl.text,
                        previewName: nameCtrl.text,
                      )
                    : await widget.authService.signInWithGoogle(
                        previewEmail: emailCtrl.text,
                        previewName: nameCtrl.text,
                      );
                if (!dialogContext.mounted) return;
                if (result.success && result.user != null) {
                  Navigator.pop(dialogContext, result.user);
                } else {
                  setModalState(() => modalError = result.errorMessage);
                }
              },
              child: const Text('Continue'),
            ),
          ],
        ),
      ),
    );

    if (user != null && mounted) {
      widget.onAuthenticated(user);
    }
  }

  Future<void> _forgotPassword() async {
    final result = await widget.authService.sendPasswordReset(_emailCtrl.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.errorMessage ?? 'Reset instructions sent.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final invite = widget.pendingInviteCode;
    return Scaffold(
      backgroundColor: HearthColors.linen,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Kin seal monogram
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: HearthColors.terracotta,
                      shape: BoxShape.circle,
                      boxShadow: HearthTheme.softShadow,
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: HearthColors.linen.withValues(alpha: 0.85),
                          width: 1.4,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'K',
                        style: HearthTheme.serifDisplay(
                          fontSize: 31,
                          color: HearthColors.linen,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('Kin', style: Theme.of(context).textTheme.displayLarge),
                  const SizedBox(height: 4),
                  Text(
                    'Home-cooked recipes, kept in the family',
                    textAlign: TextAlign.center,
                    style: HearthTheme.storyStyle(
                      fontSize: 14.5,
                      color: HearthColors.walnut,
                    ),
                  ),

                  if (invite != null && invite.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: HearthColors.sageTint,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: HearthColors.sage.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.mail_outline_rounded,
                              size: 18, color: HearthColors.sage),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Sign in to join cookbook invite $invite',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF2D3C2C),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Auth card
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: HearthColors.cardCream,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: HearthColors.divider),
                      boxShadow: HearthTheme.softShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Apple Sign-In button (Apple HIG dark pill)
                        SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _handleSocialSignIn(AuthProviderType.apple),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: HearthColors.espresso,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: const StadiumBorder(),
                              textStyle: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            icon: const Icon(Icons.apple_rounded, size: 22),
                            label: const Text('Continue with Apple'),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Google Sign-In button
                        SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _handleSocialSignIn(AuthProviderType.google),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: HearthColors.espresso,
                              side: const BorderSide(color: HearthColors.divider, width: 1.2),
                              shape: const StadiumBorder(),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 20,
                                  height: 20,
                                  decoration: const BoxDecoration(
                                    color: HearthColors.terracottaTint,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: const Text(
                                    'G',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: HearthColors.terracottaDark,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Text(
                                  'Continue with Google',
                                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Row(
                            children: [
                              const Expanded(child: Divider()),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  'or with email',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                              const Expanded(child: Divider()),
                            ],
                          ),
                        ),

                        // Segmented Sign In / Create Account switch
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: HearthColors.parchment,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _modeTab(
                                  label: 'Sign In',
                                  active: !_isSignUp,
                                  onTap: () => setState(() {
                                    _isSignUp = false;
                                    _error = null;
                                  }),
                                ),
                              ),
                              Expanded(
                                child: _modeTab(
                                  label: 'Create Account',
                                  active: _isSignUp,
                                  onTap: () => setState(() {
                                    _isSignUp = true;
                                    _error = null;
                                  }),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        if (_isSignUp) ...[
                          TextField(
                            controller: _nameCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Your Name',
                              hintText: 'e.g., Asia',
                              prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            hintText: 'you@example.com',
                            prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _passwordCtrl,
                          obscureText: _obscurePassword,
                          onSubmitted: (_) => _submitEmail(),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            hintText: _isSignUp ? 'At least 6 characters' : 'Your password',
                            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                            suffixIcon: IconButton(
                              onPressed: () =>
                                  setState(() => _obscurePassword = !_obscurePassword),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 19,
                              ),
                            ),
                          ),
                        ),

                        if (_error != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFCEBE9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: HearthColors.errorRed,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 16),
                        SizedBox(
                          height: 48,
                          child: FilledButton(
                            onPressed: _busy ? null : _submitEmail,
                            child: _busy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(_isSignUp ? 'Create Account' : 'Sign In'),
                          ),
                        ),

                        if (!_isSignUp)
                          Align(
                            alignment: Alignment.center,
                            child: TextButton(
                              onPressed: _busy ? null : _forgotPassword,
                              child: const Text('Forgot password?'),
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),
                  Text(
                    widget.authService.isCloudConnected
                        ? 'Your cookbooks stay private unless you share an invite code.'
                        : 'Accounts are stored on this device until cloud sync is connected. Every new account starts completely blank.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeTab({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Material(
      color: active ? HearthColors.cardCream : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? HearthColors.espresso : HearthColors.walnut,
            ),
          ),
        ),
      ),
    );
  }
}
