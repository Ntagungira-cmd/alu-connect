import 'constants.dart';

/// Pure, easily-testable validation helpers used across auth and forms.
class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9.!#$%&*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+$',
  );

  /// Whether [email] belongs to an allowed ALU domain. Case-insensitive.
  static bool isAluEmail(String email) {
    final normalized = email.trim().toLowerCase();
    if (!_emailRegex.hasMatch(normalized)) return false;
    final domain = normalized.split('@').last;
    return AppConstants.allowedEmailDomains.contains(domain);
  }

  static String? email(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Email is required';
    if (!_emailRegex.hasMatch(v)) return 'Enter a valid email';
    if (!isAluEmail(v)) {
      return 'Use your ALU email (@${AppConstants.aluStudentDomain})';
    }
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Password is required';
    if (v.length < 6) return 'At least 6 characters';
    return null;
  }

  static String? required(String? value, {String field = 'This field'}) {
    if ((value ?? '').trim().isEmpty) return '$field is required';
    return null;
  }
}
