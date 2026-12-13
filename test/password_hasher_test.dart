import 'package:flutter_test/flutter_test.dart';
import 'package:savequest/data/password_hasher.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PBKDF2 uses a unique salt and verifies only the matching password', () async {
    final hasher = PasswordHasher(iterations: 10000);
    final first = await hasher.hash('correct horse battery');
    final second = await hasher.hash('correct horse battery');

    expect(first.salt, isNot(second.salt));
    expect(first.hash, isNot(second.hash));
    expect(
      await hasher.verify(
        password: 'correct horse battery',
        salt: first.salt,
        expectedHash: first.hash,
      ),
      isTrue,
    );
    expect(
      await hasher.verify(
        password: 'incorrect password',
        salt: first.salt,
        expectedHash: first.hash,
      ),
      isFalse,
    );
  });
}
