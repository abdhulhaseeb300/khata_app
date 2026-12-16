import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../Provider/ledger.dart';
import '../color_scheme.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final LocalAuthentication _auth = LocalAuthentication();

  bool _isLoading = false;
  bool _isAuthenticatingBiometric = false;
  bool _canCheckBiometrics = false;
  bool _obscurePassword = true;
  bool _usePasswordInstead = false;
  String? _savedUsername;
  String? _usernameError;
  String? _passwordError;
  String? _biometricStatus;
  List<BiometricType> _availableBiometrics = [];

  bool get _hasFace => _availableBiometrics.contains(BiometricType.face);

  /// Returning user with biometrics -> show the biometric-first view.
  bool get _showBiometricFirst =>
      _savedUsername != null && _canCheckBiometrics && !_usePasswordInstead;

  @override
  void initState() {
    super.initState();
    _usernameController.addListener(_onUsernameChanged);
    _initializeLoginState();
  }

  void _onUsernameChanged() {
    if (!mounted) return;
    // If user edits the username away from the saved account, treat as switching/new entry
    if (_savedUsername != null &&
        _usernameController.text.trim() != _savedUsername) {
      setState(() {
        _savedUsername = null;
      });
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _usernameController.removeListener(_onUsernameChanged);
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------
  // Init
  // ------------------------------------------------------------------
  Future<void> _initializeLoginState() async {
    await _checkBiometricSupport();
    if (!mounted) return;
    await _loadSavedUsername();
  }

  Future<void> _checkBiometricSupport() async {
    bool canCheck = false;
    List<BiometricType> biometrics = [];

    try {
      final isSupported = await _auth.isDeviceSupported();
      final canCheckBiometrics = await _auth.canCheckBiometrics;
      canCheck = isSupported || canCheckBiometrics;
      if (canCheckBiometrics) {
        biometrics = await _auth.getAvailableBiometrics();
      }
    } catch (e) {
      debugPrint("Biometric check error: $e");
    }

    if (mounted) {
      setState(() {
        _canCheckBiometrics = canCheck;
        _availableBiometrics = biometrics;
      });
    }
  }

  Future<void> _loadSavedUsername() async {
    final prefs = await SharedPreferences.getInstance();
    final lastUser = prefs.getString('last_logged_in_username')?.trim();

    if (lastUser != null && lastUser.isNotEmpty && mounted) {
      setState(() {
        _savedUsername = lastUser;
        _usernameController.text = lastUser;
      });

      // Defer auto-prompt slightly so the first frame renders without main-thread stall
      if (_canCheckBiometrics) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _showBiometricFirst && !_isAuthenticatingBiometric) {
            _handleBiometricLogin(lastUser);
          }
        });
      }
    }
  }

  Future<void> _saveUsername(String username) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_logged_in_username', username.trim());
  }

  // ------------------------------------------------------------------
  // Auth logic
  // ------------------------------------------------------------------
  Future<void> _handleBiometricLogin(String targetUsername) async {
    final cleanUsername = targetUsername.trim();
    if (cleanUsername.isEmpty) {
      setState(() => _usernameError = 'Enter your username first');
      return;
    }
    if (_isAuthenticatingBiometric) return;

    setState(() {
      _isAuthenticatingBiometric = true;
      _biometricStatus = null;
    });

    try {
      final bool didAuthenticate = await _auth.authenticate(
        localizedReason:
        'Scan your fingerprint or face to login to $cleanUsername',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );

      if (!mounted) return;

      if (!didAuthenticate) {
        setState(() {
          _biometricStatus = 'Authentication cancelled. Tap above to retry or use password.';
        });
        return;
      }

      final provider = Provider.of<LedgerProvider>(context, listen: false);
      final exists = await provider.checkUsernameExists(cleanUsername);
      if (!mounted) return;

      if (exists) {
        await _saveUsername(cleanUsername);
        provider.setCurrentUser(cleanUsername);
        _goHome();
      } else {
        setState(() => _usePasswordInstead = true);
        _showAlert(
          'User Not Found',
          'No account found for username: $cleanUsername. Please sign in or register below.',
        );
      }
    } on PlatformException catch (e) {
      debugPrint("Biometric platform error: ${e.code} - ${e.message}");
      if (mounted) {
        setState(() {
          _biometricStatus =
          'Biometrics unavailable or locked. Use your password below.';
        });
      }
    } catch (e) {
      debugPrint("Biometric login failed: $e");
      if (mounted) {
        setState(() {
          _biometricStatus = 'Could not verify biometrics. Try again or use password.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isAuthenticatingBiometric = false);
      }
    }
  }

  bool _isValidUsernameFormat(String username) {
    final hasAt = username.contains('@');
    final hasLetter = RegExp(r'[a-zA-Z]').hasMatch(username);
    final hasNumber = RegExp(r'[0-9]').hasMatch(username);
    return hasAt && hasLetter && hasNumber && username.length >= 4;
  }

  void _goHome() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  void _showAlert(String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSubmit() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _usernameError = null;
      _passwordError = null;
      if (username.isEmpty) {
        _usernameError = 'Please enter your username';
      } else if (!_isValidUsernameFormat(username)) {
        _usernameError = 'Needs "@", a letter and a number (e.g., shop@123)';
      }
      if (password.isEmpty) {
        _passwordError = 'Please enter your password';
      }
    });
    if (_usernameError != null || _passwordError != null) return;

    setState(() => _isLoading = true);
    final provider = Provider.of<LedgerProvider>(context, listen: false);

    try {
      final exists = await provider.checkUsernameExists(username);
      if (!mounted) return;

      if (exists) {
        final success = await provider.loginUser(username, password);
        if (!mounted) return;
        setState(() => _isLoading = false);

        if (success) {
          await _saveUsername(username);
          provider.setCurrentUser(username);
          if (mounted) _goHome();
        } else {
          setState(() => _passwordError = 'Incorrect password');
        }
      } else {
        if (password.trim().length < 4) {
          setState(() {
            _isLoading = false;
            _passwordError = 'Password must be at least 4 characters';
          });
          return;
        }

        final success = await provider.registerUser(username, password.trim());
        if (!mounted) return;
        setState(() => _isLoading = false);

        if (success) {
          await _saveUsername(username);
          provider.setCurrentUser(username);
          if (mounted) _goHome();
        } else {
          _showAlert('Error', 'Failed to create account. Please try again.');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showAlert('Error', 'Something went wrong. Please try again.');
      }
    }
  }

  Future<void> _switchAccount() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('last_logged_in_username');
    if (!mounted) return;
    setState(() {
      _savedUsername = null;
      _usePasswordInstead = false;
      _biometricStatus = null;
      _usernameError = null;
      _passwordError = null;
      _usernameController.clear();
      _passwordController.clear();
    });
  }

  // ------------------------------------------------------------------
  // UI
  // ------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final headerHeight = screenHeight * 0.38;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Container(
            height: headerHeight + 40,
            decoration: const BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(36),
                bottomRight: Radius.circular(36),
              ),
            ),
          ),
          Positioned(
            top: -40,
            right: -30,
            child: _circle(140, Colors.white.withOpacity(0.07)),
          ),
          Positioned(
            top: 90,
            left: -50,
            child: _circle(120, Colors.white.withOpacity(0.05)),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    children: [
                      SizedBox(height: headerHeight * 0.12),
                      _buildHeader(),
                      const SizedBox(height: 28),
                      _buildAnimatedCard(),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circle(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withOpacity(0.3)),
          ),
          child: const Icon(Icons.menu_book, size: 44, color: Colors.white),
        ),
        const SizedBox(height: 14),
        const Text(
          'Khata',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Apna hisaab, apne haath',
          style: TextStyle(
            fontSize: 14,
            color: Colors.white.withOpacity(0.85),
          ),
        ),
      ],
    );
  }

  Widget _buildAnimatedCard() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 30 * (1 - value)),
          child: child,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 30,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _showBiometricFirst
              ? _buildBiometricView()
              : _buildFormView(),
        ),
      ),
    );
  }

  // ---------------- Biometric-first view (returning user) ----------------
  Widget _buildBiometricView() {
    return Column(
      key: const ValueKey('biometric'),
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Welcome back',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.primaryLight.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            _savedUsername ?? '',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 28),
        GestureDetector(
          onTap: _isAuthenticatingBiometric
              ? null
              : () => _handleBiometricLogin(_savedUsername ?? ''),
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.primaryGradient,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.35),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: _isAuthenticatingBiometric
                ? const Center(
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
              ),
            )
                : Icon(
              _hasFace ? Icons.face_rounded : Icons.fingerprint,
              size: 52,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          _isAuthenticatingBiometric
              ? 'Verifying...'
              : (_hasFace
              ? 'Tap to login with Face ID'
              : 'Tap to scan fingerprint'),
          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
        if (_biometricStatus != null) ...[
          const SizedBox(height: 8),
          Text(
            _biometricStatus!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.error, fontSize: 12),
          ),
        ],
        const SizedBox(height: 18),
        TextButton(
          onPressed: () => setState(() {
            _usePasswordInstead = true;
            _biometricStatus = null;
          }),
          child: const Text(
            'Use password instead',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        TextButton(
          onPressed: _switchAccount,
          child: Text(
            'Not you? Switch Account',
            style: TextStyle(color: AppColors.textHint, fontSize: 13),
          ),
        ),
      ],
    );
  }

  // ---------------- Username + password form ----------------
  Widget _buildFormView() {
    final isReturning = _savedUsername != null;
    final username = _usernameController.text;

    return Column(
      key: const ValueKey('form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isReturning ? 'Welcome back' : 'Shop Login',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          isReturning
              ? 'Enter your password to continue'
              : 'Sign in, or enter new details to create an account',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _usernameController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            if (_usernameError != null) setState(() => _usernameError = null);
          },
          decoration: _inputDecoration(
            label: 'Username (e.g., xyz@shop123)',
            icon: Icons.person_outline,
            error: _usernameError,
          ),
        ),
        if (!isReturning && username.isNotEmpty) ...[
          const SizedBox(height: 10),
          _buildChecklist(username),
        ],
        const SizedBox(height: 16),
        TextField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _isLoading ? null : _handleSubmit(),
          onChanged: (_) {
            if (_passwordError != null) setState(() => _passwordError = null);
          },
          decoration: _inputDecoration(
            label: 'Password',
            icon: Icons.lock_outline,
            error: _passwordError,
            suffix: IconButton(
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: Colors.grey,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _isLoading ? null : _handleSubmit,
                  child: _isLoading
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                      : const Text(
                    'Sign In / Register',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            if (_canCheckBiometrics) ...[
              const SizedBox(width: 12),
              SizedBox(
                width: 52,
                height: 52,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    side: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _isAuthenticatingBiometric
                      ? null
                      : () => _handleBiometricLogin(
                    _usernameController.text.trim(),
                  ),
                  child: Icon(
                    _hasFace ? Icons.face_rounded : Icons.fingerprint,
                    color: AppColors.primary,
                    size: 28,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (isReturning) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_canCheckBiometrics)
                TextButton(
                  onPressed: () => setState(() => _usePasswordInstead = false),
                  child: const Text(
                    'Use biometrics',
                    style: TextStyle(color: AppColors.primary),
                  ),
                ),
              TextButton(
                onPressed: _switchAccount,
                child: Text(
                  'Switch Account',
                  style: TextStyle(color: AppColors.textHint),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildChecklist(String username) {
    final rules = <String, bool>{
      'Contains "@"': username.contains('@'),
      'Has a letter': RegExp(r'[a-zA-Z]').hasMatch(username),
      'Has a number': RegExp(r'[0-9]').hasMatch(username),
    };

    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: rules.entries.map((e) {
        final ok = e.value;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              ok ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 15,
              color: ok ? AppColors.primary : Colors.grey.shade400,
            ),
            const SizedBox(width: 4),
            Text(
              e.key,
              style: TextStyle(
                fontSize: 12,
                color: ok ? AppColors.primary : AppColors.textHint,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? error,
    Widget? suffix,
  }) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w),
    );

    return InputDecoration(
      labelText: label,
      errorText: error,
      errorMaxLines: 2,
      prefixIcon: Icon(icon, color: AppColors.primary),
      suffixIcon: suffix,
      filled: true,
      fillColor: AppColors.background,
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      border: border(Colors.transparent),
      enabledBorder: border(Colors.grey.shade300),
      focusedBorder: border(AppColors.primary, 1.8),
      errorBorder: border(AppColors.error),
      focusedErrorBorder: border(AppColors.error, 1.8),
      floatingLabelStyle: const TextStyle(color: AppColors.primary),
    );
  }
}