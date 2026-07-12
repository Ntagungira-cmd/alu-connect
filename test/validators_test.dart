import 'package:alu_connect/core/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators.isAluEmail', () {
    test('accepts alustudent.com addresses (case-insensitive)', () {
      expect(Validators.isAluEmail('jane@alustudent.com'), isTrue);
      expect(Validators.isAluEmail('JANE@ALUSTUDENT.COM'), isTrue);
      expect(Validators.isAluEmail('  jane@alustudent.com '), isTrue);
    });

    test('accepts alueducation.com staff addresses', () {
      expect(Validators.isAluEmail('staff@alueducation.com'), isTrue);
    });

    test('rejects non-ALU domains', () {
      expect(Validators.isAluEmail('jane@gmail.com'), isFalse);
      expect(Validators.isAluEmail('jane@alustudent.com.evil.com'), isFalse);
      expect(Validators.isAluEmail('not-an-email'), isFalse);
      expect(Validators.isAluEmail(''), isFalse);
    });
  });

  group('Validators.email', () {
    test('returns null for a valid ALU email', () {
      expect(Validators.email('jane@alustudent.com'), isNull);
    });

    test('returns an error message for a non-ALU email', () {
      expect(Validators.email('jane@gmail.com'), isNotNull);
    });
  });

  group('Validators.password', () {
    test('requires at least 6 characters', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });
  });
}
