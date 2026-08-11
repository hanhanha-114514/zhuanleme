import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:zhuanleme/core/services/backup_codec.dart';

void main() {
  group('BackupCodec', () {
    test('round-trips with the production KDF cost', () async {
      final codec = BackupCodec();
      const payload = '{"salary":8000}';

      final encrypted = await codec.encrypt(payload, 'production-pass');
      final decrypted = await codec.decrypt(encrypted, 'production-pass');

      expect(decrypted, payload);
    });

    test(
      'round-trips Chinese and emoji data with a Unicode password',
      () async {
        final codec = BackupCodec.forTesting(random: Random(42));
        const payload = '{"工资":"¥8000","备注":"今天也赚到了 🎉"}';
        const password = '赚了么 safe 密码 🔐';

        final encrypted = await codec.encrypt(payload, password);
        final decrypted = await codec.decrypt(encrypted, password);

        expect(decrypted, payload);
        expect(String.fromCharCodes(encrypted), isNot(contains('¥8000')));
      },
    );

    test('rejects a wrong password without exposing details', () async {
      final codec = BackupCodec.forTesting(random: Random(7));
      final encrypted = await codec.encrypt('{"salary":8000}', 'correct-pass');

      await expectLater(
        codec.decrypt(encrypted, 'wrong-pass'),
        throwsA(
          isA<BackupCodecException>().having(
            (error) => error.message,
            'message',
            contains('密码错误'),
          ),
        ),
      );
    });

    test('rejects a tampered backup', () async {
      final codec = BackupCodec.forTesting(random: Random(9));
      final encrypted = await codec.encrypt('{"salary":8000}', 'correct-pass');
      final tampered = encrypted.toList();
      tampered[tampered.length ~/ 2] ^= 1;

      await expectLater(
        codec.decrypt(tampered, 'correct-pass'),
        throwsA(isA<BackupCodecException>()),
      );
    });

    test('uses fresh encryption material for every export', () async {
      final codec = BackupCodec.forTesting(random: Random(11));
      final first = await codec.encrypt('{"salary":8000}', 'same-password');
      final second = await codec.encrypt('{"salary":8000}', 'same-password');

      expect(first, isNot(equals(second)));
    });

    test(
      'accepts a transferred envelope with UTF-8 BOM and whitespace',
      () async {
        final codec = BackupCodec.forTesting(random: Random(21));
        final encrypted = await codec.encrypt(
          '{"platform":"android"}',
          '跨端密码123',
        );
        final transferred = <int>[0xEF, 0xBB, 0xBF, ...encrypted, 0x0D, 0x0A];

        expect(
          await codec.decrypt(transferred, '跨端密码123'),
          '{"platform":"android"}',
        );
      },
    );
  });
}
