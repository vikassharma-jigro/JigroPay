import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';

class BiometricService {
  final LocalAuthentication _auth;
  String? _lastError;

  /// Returns the last error message encountered during biometric operations.
  String? get lastError => _lastError;

  BiometricService({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  /// Checks whether the device hardware supports biometrics or device credentials.
  Future<bool> isDeviceSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (e) {
      debugPrint('⚠️ [BiometricService] Error checking isDeviceSupported: $e');
      return false;
    }
  }

  /// Checks whether any authentication (biometric or passcode) is available.
  Future<bool> canAuthenticate() async {
    try {
      final bool isSupported = await _auth.isDeviceSupported();
      final bool canCheck = await _auth.canCheckBiometrics;
      return isSupported || canCheck;
    } catch (e) {
      debugPrint('⚠️ [BiometricService] Error checking canAuthenticate: $e');
      return false;
    }
  }

  /// Safely determines whether the device supports biometrics and has
  /// enrolled biometric credentials (fingerprint, Face ID, etc.) available.
  Future<bool> canCheckBiometrics() async {
    try {
      final bool isSupported = await _auth.isDeviceSupported();
      if (!isSupported) return false;

      final bool canCheck = await _auth.canCheckBiometrics;
      if (!canCheck) return false;

      final List<BiometricType> availableBiometrics = await _auth
          .getAvailableBiometrics();
      return availableBiometrics.isNotEmpty;
    } on PlatformException catch (e) {
      debugPrint(
        '⚠️ [BiometricService] PlatformException in canCheckBiometrics: ${e.code} - ${e.message}',
      );
      _lastError = _friendlyErrorMessage(e.code, e.message);
      return false;
    } catch (e) {
      debugPrint('⚠️ [BiometricService] Error in canCheckBiometrics: $e');
      _lastError = 'Error checking biometrics: $e';
      return false;
    }
  }

  /// Returns available biometric types (e.g., face, fingerprint).
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } catch (e) {
      debugPrint(
        '⚠️ [BiometricService] Error fetching available biometrics: $e',
      );
      return [];
    }
  }

  /// Prompts the user with native biometric authentication.
  /// Set [biometricOnly] to false to allow fallback to device passcode/PIN
  /// when biometric hardware is not enrolled or temporarily unavailable.
  /// Returns `true` if authentication succeeds, `false` otherwise.
  Future<bool> authenticate({
    String? reason,
    bool biometricOnly = false,
  }) async {
    _lastError = null;
    try {
      final bool isSupported = await _auth.isDeviceSupported();
      if (!isSupported) {
        _lastError = 'Device not supported for biometric authentication.';
        debugPrint(
          '⚠️ [BiometricService] Device not supported for biometric authentication',
        );
        return false;
      }

      final localizedReason =
          reason ??
          'Please authenticate to verify your identity for attendance.';

      return await _auth.authenticate(
        localizedReason: localizedReason,
        authMessages: const <AuthMessages>[
          AndroidAuthMessages(
            signInTitle: 'Biometric Authentication',
            cancelButton: 'Cancel',
            signInHint: 'Verify your identity',
          ),
          IOSAuthMessages(cancelButton: 'Cancel'),
        ],
        biometricOnly: biometricOnly,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException catch (e) {
      debugPrint(
        '⚠️ [BiometricService] LocalAuthException during authentication: ${e.code.name} - ${e.description}',
      );
      _lastError = _friendlyErrorMessage(e.code.name, e.description);
      return false;
    } on PlatformException catch (e) {
      debugPrint(
        '⚠️ [BiometricService] PlatformException during authentication: ${e.code} - ${e.message}',
      );
      _lastError = _friendlyErrorMessage(e.code, e.message);
      return false;
    } catch (e) {
      debugPrint(
        '⚠️ [BiometricService] Unexpected error during authentication: $e',
      );
      _lastError = 'Unexpected authentication error: $e';
      return false;
    }
  }

  String _friendlyErrorMessage(String code, String? message) {
    switch (code) {
      case 'NotAvailable':
      case 'noBiometricHardware':
      case 'biometricHardwareTemporarilyUnavailable':
        return 'Biometric services are unavailable. Please ensure Face ID is enabled in Settings.';
      case 'NotEnrolled':
      case 'noBiometricsEnrolled':
        return 'No biometrics enrolled. Please set up Face ID or Passcode in device settings.';
      case 'PasscodeNotSet':
      case 'noCredentialsSet':
        return 'Device passcode is not set. Please set a screen lock passcode in settings.';
      case 'LockedOut':
      case 'temporaryLockout':
        return 'Biometrics locked out due to multiple attempts. Unlock with passcode first.';
      case 'PermanentlyLockedOut':
      case 'biometricLockout':
        return 'Biometrics permanently locked out. Please unlock with passcode in settings.';
      case 'UserCanceled':
      case 'user_canceled':
      case 'userCanceled':
        return 'Authentication was cancelled.';
      default:
        return message ?? 'Authentication failed ($code).';
    }
  }
}
