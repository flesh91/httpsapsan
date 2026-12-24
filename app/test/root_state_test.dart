import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/capture.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/root.dart';

void main() {
  group('RootState', () {
    test('parses the host answer, unknown as absent', () {
      expect(RootState.parse('granted'), RootState.granted);
      expect(RootState.parse('present'), RootState.present);
      expect(RootState.parse('denied'), RootState.denied);
      expect(RootState.parse('absent'), RootState.absent);
      expect(RootState.parse(null), RootState.absent);
      expect(RootState.parse('yes'), RootState.absent);
    });

  });

  group('CA trust', () {
    test('the key changes with the certificate and with each store', () {
      // The core reads "system" from this key (AutoBypass::ca_in_system_store).
      expect(caTrustKey('abcd1234', user: false, system: false), 'abcd1234:');
      expect(caTrustKey('abcd1234', user: true, system: false), 'abcd1234:user');
      expect(caTrustKey('abcd1234', user: true, system: true), 'abcd1234:user,system');
      expect(caTrustKey('abcd1234', user: false, system: true), 'abcd1234:system');
      // Installed again with the logs of Android 17: refused hosts get another try.
      expect(caTrustKey('abcd1234', user: true, system: true, logsMissing: true), 'abcd1234:user,system,no-logs');
      expect(caTrustKey('ffff0000', user: true, system: false), isNot(caTrustKey('abcd1234', user: true, system: false)));
    });

    test('the main screen notice', () {
      expect(certNoticeOf(user: false, system: false), CertNotice.missing);
      // In the user store only: not as if everything were decrypted.
      expect(certNoticeOf(user: true, system: false), CertNotice.userOnly);
      expect(certNoticeOf(user: true, system: true), CertNotice.none);
      expect(certNoticeOf(user: false, system: true), CertNotice.none);
    });
  });

  group('refused certificate', () {
    const user = 'The app rejected the HttpSapsan certificate (received fatal alert: CertificateUnknown). '
        'Most apps do not trust a certificate in the user store; others pin certificates. The host is now tunnelled without decryption.';
    const system = 'The app rejected the HttpSapsan certificate (received fatal alert: BadCertificate) although it is in '
        'the system store: the app most likely pins certificates. The host is now tunnelled without decryption.';

    test('is recognised', () {
      expect(isCertRejection(user), isTrue);
      expect(isCertRejection(system), isTrue);
      expect(isCertRejection('Connect timeout'), isFalse);
      expect(isCertRejection(null), isFalse);
    });

    test('without the system CA the reason is the user certificate', () {
      for (final uk in [false, true]) {
        final text = T(uk).flowError(user);
        expect(text, contains(uk ? 'не довіряє користувацькому сертифікату' : 'does not trust the HttpSapsan certificate in the user store'));
        expect(text, contains('(received fatal alert: CertificateUnknown)'));
        expect(text, contains(uk ? 'лише метадані' : 'metadata only'));
      }
    });

    test('with the system CA the reason is pinning', () {
      for (final uk in [false, true]) {
        final text = T(uk).flowError(system);
        expect(text, contains(uk ? 'пінить' : 'pins certificates'));
        expect(text, isNot(contains(uk ? 'не довіряє користувацькому' : 'in the user store')));
      }
    });

    test('in no store the reason is the missing certificate, not the user store', () {
      const missing = 'The app rejected the HttpSapsan certificate (received fatal alert: CertificateUnknown): it is not '
          'installed on the phone, so no app trusts it. The host is now tunnelled without decryption.';
      expect(isCertRejection(missing), isTrue);
      for (final uk in [false, true]) {
        final text = T(uk).flowError(missing);
        expect(text, contains(uk ? 'не встановлено' : 'not installed'));
        expect(text, contains('(received fatal alert: CertificateUnknown)'));
        expect(text, isNot(contains(uk ? 'користувацьк' : 'user store')));
        expect(text, isNot(contains(uk ? 'пінить' : 'pins')));
      }
    });

    test('the host card follows the CA store', () {
      expect(T(true).hostRejectedText(CertNotice.userOnly), contains('не довіряє користувацькому сертифікату'));
      expect(T(true).hostRejectedText(CertNotice.none), contains('пінить'));
      final missing = T(true).hostRejectedText(CertNotice.missing);
      expect(missing, contains('не встановлено'));
      expect(missing, isNot(contains('користувацьк')));
      expect(certNoticeOf(user: false, system: false), CertNotice.missing);
      expect(T(true).tunnelledBadge, 'Лише метадані');
      expect(T(false).tunnelledBadge, 'Metadata only');
    });

    test('a tunnel is explained by where the CA is', () {
      for (final uk in [false, true]) {
        final l = T(uk);
        expect(l.notDecryptedReason('TLS tunnel', null, ca: CertNotice.userOnly),
            contains(uk ? 'не довіряє користувацькому' : 'does not trust a user certificate'));
        final pinned = l.notDecryptedReason('TLS tunnel', null, ca: CertNotice.none);
        expect(pinned, contains(uk ? 'пінить' : 'pins'));
        expect(pinned, isNot(contains(uk ? 'не довіряє користувацькому' : 'user certificate')));
        expect(l.notDecryptedReason('TLS tunnel', null, ca: CertNotice.missing), contains(uk ? 'не встановлено' : 'not installed'));
      }
    });

    test('other errors stay as they are in English', () {
      expect(T(false).flowError('Connect timeout'), 'Connect timeout');
      expect(T(true).flowError('Connect timeout'), 'Час з\'єднання вичерпано');
    });
  });

  group('capture scope', () {

    test('attestation services are not decrypted by default, once: taken off, they stay off', () {
      expect(AppSettings().bypassHosts, attestationHosts);
      // Settings from before get them after the user's own hosts, without doubles.
      final old = AppSettings.fromJson({
        'bypassHosts': ['bank.example.com', attestationHosts.first],
      });
      expect(old.bypassHosts, ['bank.example.com', ...attestationHosts]);
      old.bypassHosts = ['bank.example.com'];
      expect(AppSettings.fromJson(old.toJson()).bypassHosts, ['bank.example.com']);
    });

    test('settings saved before the whole-phone choice existed start with nothing picked', () {
      final old = AppSettings.fromJson({'onlyApps': <Object>[], 'keepHistory': false});
      expect(old.captureWholePhone, isFalse);
      expect(old.hasScope, isFalse);
      // The other fields are read as before.
      expect(old.keepHistory, isFalse);
      expect(AppSettings.fromJson({'onlyApps': ['com.a']}).hasScope, isTrue);
    });

    test('the whole-phone flag survives a save, and a wrong type keeps the default', () {
      final s = AppSettings()..chooseWholePhone();
      final back = AppSettings.fromJson(s.toJson());
      expect(back.captureWholePhone, isTrue);
      expect(back.hasScope, isTrue);
      expect(AppSettings.fromJson({'captureWholePhone': 'yes', 'bodyLimitMb': 4}).captureWholePhone, isFalse);
      expect(AppSettings.fromJson({'captureWholePhone': 'yes', 'bodyLimitMb': 4}).bodyLimitMb, 4);
    });

    test('the whole phone and picked apps exclude each other', () {
      final s = AppSettings(onlyApps: ['com.a', 'com.b']);
      s.chooseWholePhone();
      expect(s.onlyApps, isEmpty);
      expect(s.captureWholePhone, isTrue);
      s.addApp('com.c');
      expect(s.onlyApps, ['com.c']);
      expect(s.captureWholePhone, isFalse);
      // An app already there is not added twice.
      s.addApp('com.c');
      expect(s.onlyApps, ['com.c']);
    });

    test('Undo of an app removal ends a whole-phone choice made meanwhile', () {
      // Shop swiped away, the whole phone chosen over the empty list, then Undo.
      final s = AppSettings(onlyApps: ['com.a', 'com.shop', 'com.b']);
      s.onlyApps = [...s.onlyApps]..remove('com.shop');
      s.chooseWholePhone();
      s.restoreApp('com.shop', 1);
      expect(s.onlyApps, ['com.shop']);
      expect(s.captureWholePhone, isFalse);
      // Back in its place when the rest is still there.
      final t = AppSettings(onlyApps: ['com.a', 'com.b'])..restoreApp('com.shop', 1);
      expect(t.onlyApps, ['com.a', 'com.shop', 'com.b']);
      // An index past the end puts it last; one already there is not doubled.
      expect((AppSettings(onlyApps: ['com.a'])..restoreApp('com.shop', 5)).onlyApps, ['com.a', 'com.shop']);
      expect((AppSettings(onlyApps: ['com.shop'])..restoreApp('com.shop', 0)).onlyApps, ['com.shop']);
    });

    test('Undo of a whole-phone removal does not drop apps picked meanwhile', () {
      expect(AppSettings().canRestoreWholePhone, isTrue);
      expect(AppSettings(onlyApps: ['com.a']).canRestoreWholePhone, isFalse);
      expect((AppSettings()..chooseWholePhone()).canRestoreWholePhone, isFalse);
    });

    test('a file holding both the whole phone and apps keeps the apps', () {
      final s = AppSettings.fromJson({'onlyApps': ['com.a'], 'captureWholePhone': true});
      expect(s.onlyApps, ['com.a']);
      expect(s.captureWholePhone, isFalse);
      expect(AppSettings.fromJson({'onlyApps': <Object>[], 'captureWholePhone': true}).captureWholePhone, isTrue);
    });

  });

  test('UI texts have no long dashes', () {
    for (final uk in [false, true]) {
      final l = T(uk);
      for (final s in [
        l.certUserOnly, l.rootGranted, l.rootPresent, l.rootDenied, l.rootMissing, l.askRoot, l.askRootAgain,
        l.iHaveRoot, l.rootNotGranted, l.rootStillMissing, l.checkRootAgain, l.rootLost,
        for (final ca in CertNotice.values) ...[
          l.hostRejectedText(ca),
          l.notDecryptedReason('TLS tunnel', null, ca: ca),
        ],
        l.autoBypassText, l.autoBypassedText, l.withoutRootText,
        l.wholePhone, l.wholePhoneTitle, l.wholePhoneNote, l.wholePhoneConfirmTitle, l.wholePhoneConfirmText(2),
        l.pickScopeHint, l.noScope, l.lastAppTitle, l.lastAppText,
        l.addAppsHint, l.notCapturingTitle, l.capturingTitle, l.change,
        for (final ca in CertNotice.values) l.certState(ca),
        for (final st in RootState.values) l.rootStateText(st.name),
      ]) {
        expect(s.contains('\u2014'), isFalse, reason: s);
      }
    }
  });
}
