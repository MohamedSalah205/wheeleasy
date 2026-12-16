import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';

class LocalAuthApi {
  static final _auth = LocalAuthentication();

  static Future<bool> hasBiometrics() async {
    try {
      final isSupported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      return isSupported && canCheck;
    } on PlatformException catch (e) {
      debugPrint('Biometrics check error: $e');
      return false;
    }
  }

  static Future<bool> authenticate() async {
    try {
      final isAvailable = await hasBiometrics();
      if (!isAvailable) return false;

      return await _auth.authenticate(
        localizedReason: 'USE Fingerprint to Authenticate',
        options: const AuthenticationOptions(
          useErrorDialogs: true,
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
    } on PlatformException catch (e) {
      debugPrint('Authentication error: $e');
      return false;
    }
  }
}

class AuthenticationScreen extends StatefulWidget {
  const AuthenticationScreen({super.key});

  @override
  _AuthenticationScreenState createState() => _AuthenticationScreenState();
}

class _AuthenticationScreenState extends State<AuthenticationScreen> {
  bool _isAuthenticating = false;
  bool _biometricsAvailable = false;
  bool _showSuccessAnimation = false;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    final available = await LocalAuthApi.hasBiometrics();
    setState(() => _biometricsAvailable = available);

    if (available) {
      _authenticate();
    }
  }

  Future<void> _authenticate() async {
    setState(() {
      _isAuthenticating = true;
      _showSuccessAnimation = false;
    });

    try {
      final isAuthenticated = await LocalAuthApi.authenticate();

      if (isAuthenticated) {
        setState(() => _showSuccessAnimation = true);
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/home');
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Authentication failed. Please try again.')),
        );
      }
    } finally {
      if (mounted && !_showSuccessAnimation) {
        setState(() => _isAuthenticating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_showSuccessAnimation) ...[
                Lottie.asset(
                  'assets/An.json',
                  width: 300,
                  height: 300,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Login Successful!',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ] else if (!_biometricsAvailable) ...[
                const Icon(Icons.error_outline, size: 50, color: Colors.red),
                const SizedBox(height: 20),
                const Text(
                  'Biometric authentication not available',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Please check your device settings or use an alternative authentication method.',
                  textAlign: TextAlign.center,
                ),
              ] else if (_isAuthenticating) ...[
                const CircularProgressIndicator(),
                const SizedBox(height: 20),
                const Text('Authenticating...'),
              ] else ...[
                IconButton(
                  iconSize: 80,
                  icon: const Icon(Icons.fingerprint),
                  onPressed: _authenticate,
                ),
                const SizedBox(height: 20),
                const Text('Tap the fingerprint icon to authenticate'),
                const SizedBox(height: 30),
                TextButton(
                  onPressed: _authenticate,
                  child: const Text('TRY AGAIN'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
