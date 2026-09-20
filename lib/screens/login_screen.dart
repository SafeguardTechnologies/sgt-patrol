import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../theme/theme.dart';

class OperatorSession extends ChangeNotifier {
  bool _authenticated = false;
  String? _operatorName;
  String? _operatorId;

  bool get isAuthenticated => _authenticated;
  String? get operatorName => _operatorName;
  String? get operatorId => _operatorId;

  void signIn({
    required String operatorId,
    required String operatorName,
  }) {
    _authenticated = true;
    _operatorId = operatorId;
    _operatorName = operatorName;
    notifyListeners();
  }

  void signOut() {
    _authenticated = false;
    _operatorId = null;
    _operatorName = null;
    notifyListeners();
  }
}

const Map<String, Map<String, String>> prototypeOperators = {
  'operator01': {
    'password': 'SGT2026',
    'name': 'Operator 01',
  },
  'operator02': {
    'password': 'SGT2026',
    'name': 'Operator 02',
  },
};

class AuthGate extends StatelessWidget {
  final Widget child;
  const AuthGate({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<OperatorSession>();
    if (!session.isAuthenticated) {
      return const LoginScreen();
    }
    return child;
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _operatorController = TextEditingController();
  final _passwordController = TextEditingController();

  final _operatorFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _obscurePassword = true;
  bool _isSigningIn = false;
  String? _errorMessage;

  @override
  void dispose() {
    _operatorController.dispose();
    _passwordController.dispose();
    _operatorFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    _operatorFocus.unfocus();
    _passwordFocus.unfocus();

    final operatorId = _operatorController.text.trim().toLowerCase();
    final password = _passwordController.text;

    if (operatorId.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Enter your operator ID and password.';
      });
      return;
    }

    setState(() {
      _isSigningIn = true;
      _errorMessage = null;
    });

    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    final account = prototypeOperators[operatorId];
    if (account == null || account['password'] != password) {
      setState(() {
        _isSigningIn = false;
        _errorMessage = 'Invalid operator credentials.';
      });
      return;
    }

    context.read<OperatorSession>().signIn(
          operatorId: operatorId,
          operatorName: account['name']!,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SGTColors.navyDeep,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'ARGUS',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 28,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 2.0,
                      color: SGTColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'OPERATOR CONTROL SYSTEM',
                    style: TextStyle(
                      fontFamily: 'Google Sans',
                      fontSize: 9,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 1.8,
                      color: SGTColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 32),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: SGTColors.surface,
                      border: Border.all(color: SGTColors.border, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'AUTHENTICATION',
                          style: TextStyle(
                            fontFamily: 'Google Sans',
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 1.2,
                            color: SGTColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Enter operator credentials to access ARGUS assets.',
                          style: TextStyle(
                            fontFamily: 'Google Sans',
                            fontSize: 11,
                            color: SGTColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 20),

                        _DesktopSafeField(
                          controller: _operatorController,
                          focusNode: _operatorFocus,
                          label: 'USERNAME',
                          hint: 'Enter operator identifier',
                          enabled: !_isSigningIn,
                          onSubmitted: () => _passwordFocus.requestFocus(),
                        ),
                        const SizedBox(height: 14),

                        _DesktopSafeField(
                          controller: _passwordController,
                          focusNode: _passwordFocus,
                          label: 'PASSWORD',
                          hint: 'Enter password',
                          obscureText: _obscurePassword,
                          enabled: !_isSigningIn,
                          onSubmitted: _signIn,
                          suffix: IconButton(
                            onPressed: _isSigningIn
                                ? null
                                : () => setState(() => _obscurePassword = !_obscurePassword),
                            icon: Icon(
                              _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              size: 16,
                              color: SGTColors.textMuted,
                            ),
                          ),
                        ),

                        if (_errorMessage != null) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(Icons.error_outline, size: 14, color: SGTColors.danger),
                              const SizedBox(width: 6),
                              Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  fontFamily: 'Google Sans',
                                  fontSize: 10,
                                  color: SGTColors.danger,
                                ),
                              ),
                            ],
                          ),
                        ],

                        const SizedBox(height: 22),

                        GestureDetector(
                          onTap: _isSigningIn ? null : _signIn,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: SGTColors.surfaceRaised,
                              border: Border.all(color: SGTColors.textPrimary, width: 1),
                            ),
                            child: Center(
                              child: _isSigningIn
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(strokeWidth: 1.5, color: SGTColors.textPrimary),
                                    )
                                  : const Text(
                                      'SIGN IN',
                                      style: TextStyle(
                                        fontFamily: 'Google Sans',
                                        fontSize: 10,
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: 1.2,
                                        color: SGTColors.textPrimary,
                                      ),
                                    ),
                            ),
                          ),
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
    );
  }
}

/// Fully self-contained desktop text field that avoids the Windows OS IME
/// buffer by keeping text strictly in Dart memory and handling physical keystrokes directly.
class _DesktopSafeField extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final String hint;
  final bool obscureText;
  final bool enabled;
  final VoidCallback? onSubmitted;
  final Widget? suffix;

  const _DesktopSafeField({
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.hint,
    this.obscureText = false,
    this.enabled = true,
    this.onSubmitted,
    this.suffix,
  });

  @override
  State<_DesktopSafeField> createState() => _DesktopSafeFieldState();
}

class _DesktopSafeFieldState extends State<_DesktopSafeField> with SingleTickerProviderStateMixin {
  late AnimationController _cursorBlink;

  @override
  void initState() {
    super.initState();
    _cursorBlink = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);

    widget.focusNode.addListener(_onFocusChange);
    widget.controller.addListener(_onTextChange);
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  void _onTextChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _cursorBlink.dispose();
    widget.focusNode.removeListener(_onFocusChange);
    widget.controller.removeListener(_onTextChange);
    super.dispose();
  }

  void _handleKey(KeyEvent event) {
    if (!widget.enabled) return;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return;

    final key = event.logicalKey;
    final currentText = widget.controller.text;

    if (key == LogicalKeyboardKey.backspace) {
      if (currentText.isNotEmpty) {
        widget.controller.text = currentText.substring(0, currentText.length - 1);
      }
      return;
    }

    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      widget.onSubmitted?.call();
      return;
    }

    if (key == LogicalKeyboardKey.tab) {
      widget.onSubmitted?.call();
      return;
    }

    // Capture printable characters
    final char = event.character;
    if (char != null && char.isNotEmpty && char.codeUnitAt(0) >= 32) {
      widget.controller.text = currentText + char;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasFocus = widget.focusNode.hasFocus;
    final text = widget.controller.text;
    final displayText = widget.obscureText ? '•' * text.length : text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(
            fontFamily: 'Google Sans',
            fontSize: 8,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.0,
            color: SGTColors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        KeyboardListener(
          focusNode: widget.focusNode,
          autofocus: false,
          onKeyEvent: _handleKey,
          child: GestureDetector(
            onTap: () {
              if (widget.enabled) {
                widget.focusNode.requestFocus();
              }
            },
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: SGTColors.navyDeep,
                border: Border.all(
                  color: hasFocus ? SGTColors.textPrimary : SGTColors.border,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: displayText.isEmpty
                        ? Row(
                            children: [
                              if (hasFocus)
                                AnimatedBuilder(
                                  animation: _cursorBlink,
                                  builder: (context, child) => Opacity(
                                    opacity: _cursorBlink.value,
                                    child: Container(
                                      width: 1.5,
                                      height: 14,
                                      color: SGTColors.textPrimary,
                                    ),
                                  ),
                                ),
                              Text(
                                widget.hint,
                                style: const TextStyle(
                                  fontFamily: 'Google Sans',
                                  fontSize: 11,
                                  color: SGTColors.textMuted,
                                ),
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Flexible(
                                child: Text(
                                  displayText,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Google Sans',
                                    fontSize: 12,
                                    color: SGTColors.textPrimary,
                                  ),
                                ),
                              ),
                              if (hasFocus)
                                AnimatedBuilder(
                                  animation: _cursorBlink,
                                  builder: (context, child) => Opacity(
                                    opacity: _cursorBlink.value,
                                    child: Container(
                                      width: 1.5,
                                      height: 14,
                                      margin: const EdgeInsets.only(left: 2),
                                      color: SGTColors.textPrimary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                  ),
                  if (widget.suffix != null) widget.suffix!,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}