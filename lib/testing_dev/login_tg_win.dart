import 'dart:convert';
import 'dart:math';

import 'package:oidc/oidc.dart';

String _randomUrlSafe(int length) {
  final rng = Random.secure();
  final bytes = List<int>.generate(length, (_) => rng.nextInt(256));
  return base64UrlEncode(bytes).replaceAll('=', '');
}

final manager = OidcUserManager.lazy(
  discoveryDocumentUri: OidcUtils.getOpenIdConfigWellKnownUri(
    Uri.parse('https://oauth.telegram.org/.well-known/openid-configuration'),
  ),
  clientCredentials: OidcClientAuthentication.clientSecretBasic(
    clientId: '9...754',
    clientSecret: '0...F46A',
  ),
  store: OidcMemoryStore(),
  settings: OidcUserManagerSettings(
    scope: ['openid', 'profile', 'phone', 'telegram:bot_access'],
    redirectUri: Uri.parse('http://127.0.0.1:0/callback'),
  ),
);

//2. init()

// //5. logout
// await manager.logout();

Future<String> signInWithTelegramWindows() async {
  await manager.init();

  //3. listen to user changes
  manager.userChanges().listen((user) {
    print('currentUser changed to $user');
  });

  //4. login
  final newUser = await manager.loginAuthorizationCodeFlow();
  return '$newUser';
}
