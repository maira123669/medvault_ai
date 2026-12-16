import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/offline_pin_service.dart';

const Color _teal = Color(0xFF10988B);
const Color _dark = Color(0xFF173E3B);
const Color _background = Color(0xFFF7FBFA);

class PinSetupScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const PinSetupScreen({
    super.key,
    required this.onComplete,
  });

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _savePin() async {
    final pin = _pinController.text;
    final confirm = _confirmController.text;

    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      setState(() => _error = 'Enter a six-digit PIN.');
      return;
    }

    if (pin != confirm) {
      setState(() => _error = 'The PINs do not match.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await OfflinePinService.instance.setupPin(pin);

      if (!mounted) return;
      widget.onComplete();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not save PIN. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  const Icon(
                    Icons.health_and_safety_rounded,
                    color: _teal,
                    size: 64,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Create Offline PIN',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: _dark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Set a six-digit PIN to access your locally saved '
                    'MedVault information when you are offline.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54, height: 1.5),
                  ),
                  const SizedBox(height: 30),
                  _pinField(_pinController, 'Enter six-digit PIN'),
                  const SizedBox(height: 16),
                  _pinField(_confirmController, 'Confirm PIN'),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      _error!,
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _savePin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _teal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _saving
                          ? const CircularProgressIndicator(
                              color: Colors.white,
                            )
                          : const Text(
                              'Save PIN',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Your PIN is stored as a secure password hash. '
                    'It is not saved as plain text.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),

                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pinField(TextEditingController controller, String hint) {
    return TextField(
      controller: controller,
      obscureText: true,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(6),
      ],
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.lock_outline, color: _teal),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class PinUnlockScreen extends StatefulWidget {
  final ValueChanged<Map<String, String>> onUnlocked;
  final VoidCallback onLoginWithAnotherAccount;

  const PinUnlockScreen({
    super.key,
    required this.onUnlocked,
    required this.onLoginWithAnotherAccount,
  });

  @override
  State<PinUnlockScreen> createState() => _PinUnlockScreenState();
}

class _PinUnlockScreenState extends State<PinUnlockScreen> {
  final _pinController = TextEditingController();

  bool _checking = false;
  String? _error;
  int _remainingSeconds = 0;

  @override
  void initState() {
    super.initState();
    _refreshLockStatus();
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _refreshLockStatus() async {
    final service = OfflinePinService.instance;
    final locked = await service.isLocked();
    final seconds = await service.remainingLockSeconds();

    if (!mounted) return;

    setState(() {
      _remainingSeconds = locked ? seconds : 0;
    });
  }

  Future<void> _unlock() async {
    if (_checking) return;

    final pin = _pinController.text;

    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      setState(() => _error = 'Enter your six-digit PIN.');
      return;
    }

    final service = OfflinePinService.instance;

    if (await service.isLocked()) {
      await _refreshLockStatus();
      if (!mounted) return;
      setState(() {
        _error = 'Too many attempts. Please wait before trying again.';
      });
      return;
    }

    setState(() {
      _checking = true;
      _error = null;
    });

    try {
      final valid = await service.verifyPin(pin);

      if (!mounted) return;

      if (!valid) {
        await _refreshLockStatus();
        if (!mounted) return;

        setState(() {
          _error = _remainingSeconds > 0
              ? 'PIN locked. Try again in $_remainingSeconds seconds.'
              : 'Incorrect PIN. Please try again.';
          _pinController.clear();
        });
        return;
      }

      final account = await service.getSavedAccount();

      if (!mounted) return;

      if (account == null) {
        setState(() => _error = 'No saved account was found.');
        return;
      }

      widget.onUnlocked(account);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Unable to verify PIN on this device.');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  const Icon(
                    Icons.lock_person_rounded,
                    color: _teal,
                    size: 66,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Welcome Back',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: _dark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Enter your offline PIN to open your local '
                    'MedVault workspace.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54, height: 1.5),
                  ),
                  const SizedBox(height: 30),
                  TextField(
                    controller: _pinController,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    decoration: InputDecoration(
                      hintText: 'Six-digit PIN',
                      prefixIcon: const Icon(
                        Icons.lock_outline,
                        color: _teal,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (_) => _unlock(),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _checking || _remainingSeconds > 0
                          ? null
                          : _unlock,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _teal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _checking
                          ? const CircularProgressIndicator(
                              color: Colors.white,
                            )
                          : const Text(
                              'Unlock Offline Workspace',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Offline mode provides access only to locally saved '
                    'information. Online sign-in is required for cloud services.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 18),
                  TextButton(
                    onPressed: widget.onLoginWithAnotherAccount,
                    child: const Text(
                      'Login with another account',
                      style: TextStyle(
                        color: _teal,
                        fontWeight: FontWeight.bold,
                      ),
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



