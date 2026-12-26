/// What the app says of the security findings the core made (core/src/findings.rs): a title, why
/// it matters and how to fix it for each rule, in the language of the app, and the entries of the
/// OWASP lists and of CWE it belongs to.
library;

import 'l10n.dart';
import 'src/rust/api/model.dart';

/// Findings of one [Finding.group] with the same mark: the same problem of a host in several of its
/// endpoints, which the list shows as one. Never empty; the worst, latest one is first.
typedef FindingGroup = List<Finding>;

/// [all] by groups, in the order of the first of each.
List<FindingGroup> groupFindings(Iterable<Finding> all) {
  final groups = <(String, FindingVerdict?), FindingGroup>{};
  for (final f in all) {
    (groups[(f.group, f.verdict)] ??= []).add(f);
  }
  return groups.values.toList();
}

String findingTitle(FlowFinding f) {
  final s = f.subject;
  final sent = f.place != FindingPlace.responseBody && f.place != FindingPlace.responseHeader;
  return switch (f.rule) {
    FindingRule.secretKey => sent ? t.fdSecretSent(s) : t.fdSecretAnswer(s),
    FindingRule.tokenElsewhere => t.fdTokenElsewhere(s),
    FindingRule.passwordInUrl => t.fdPasswordUrl,
    FindingRule.tokenInUrl => t.fdTokenUrl,
    FindingRule.cleartextLogin => t.fdCleartextLogin,
    FindingRule.cleartext => t.fdCleartext,
    FindingRule.jwtForgeable => s.startsWith('alg') ? t.fdJwtUnsigned : t.fdJwtGuessable(s),
    FindingRule.jwtLong => int.tryParse(s) == null ? t.fdJwtForever : t.fdJwtLong(int.parse(s)),
    FindingRule.passwordInResponse => t.fdPasswordAnswer,
    FindingRule.clientTrusted => t.fdClientTrusted(s),
    FindingRule.objectId => t.fdObjectId(s),
    FindingRule.serverError => t.fdServerError(s),
    FindingRule.internalAddress => t.fdInternal,
    FindingRule.serverVersion => t.fdVersion(s),
    FindingRule.cardNumber => t.fdCard,
    FindingRule.personalToTracker => switch (s) {
      'phone' => t.fdTrackerPhone,
      'location' => t.fdTrackerLocation,
      'iban' => t.fdTrackerIban,
      _ => t.fdTrackerEmail,
    },
    FindingRule.personalCleartext => t.fdPersonalClear,
    FindingRule.sharedLogin => t.fdSharedLogin(s),
    FindingRule.personalInUrl => s == 'phone' ? t.fdUrlPhone : t.fdUrlEmail,
    FindingRule.personLookup => s == 'phone' ? t.fdLookupPhone : t.fdLookupEmail,
    FindingRule.databaseLogin => t.fdDatabase,
    FindingRule.serverFile => t.fdServerFile(s),
    FindingRule.javaObject => t.fdJavaObject,
    FindingRule.custom => f.custom?.title ?? '',
  };
}

/// A rule of the user's that runs a built-in check says what that check says, unless it has its own words.
String _own(String? words, FindingRule? base, String Function(FindingRule) builtin) =>
    (words ?? '').isNotEmpty || base == null || base == FindingRule.custom ? words ?? '' : builtin(base);

String findingWhy(FlowFinding f) => _why(f.rule, f);

String _why(FindingRule rule, FlowFinding f) => switch (rule) {
  FindingRule.secretKey => t.fdSecretWhy,
  FindingRule.tokenElsewhere => t.fdTokenElsewhereWhy,
  FindingRule.passwordInUrl => t.fdPasswordUrlWhy,
  FindingRule.tokenInUrl => t.fdTokenUrlWhy,
  FindingRule.cleartextLogin => t.fdCleartextLoginWhy,
  FindingRule.cleartext => t.fdCleartextWhy,
  FindingRule.jwtForgeable => t.fdJwtForgeWhy,
  FindingRule.jwtLong => t.fdJwtLongWhy,
  FindingRule.passwordInResponse => t.fdPasswordAnswerWhy,
  FindingRule.clientTrusted => t.fdClientTrustedWhy,
  FindingRule.objectId => t.fdObjectIdWhy,
  FindingRule.serverError => t.fdServerErrorWhy,
  FindingRule.internalAddress => t.fdInternalWhy,
  FindingRule.serverVersion => t.fdVersionWhy,
  FindingRule.cardNumber => t.fdCardWhy,
  FindingRule.personalToTracker => t.fdTrackerWhy,
  FindingRule.personalCleartext => t.fdPersonalClearWhy,
  FindingRule.sharedLogin => t.fdSharedLoginWhy,
  FindingRule.personalInUrl => t.fdUrlPersonWhy,
  FindingRule.personLookup => t.fdLookupWhy,
  FindingRule.databaseLogin => t.fdDatabaseWhy,
  FindingRule.serverFile => t.fdServerFileWhy,
  FindingRule.javaObject => t.fdJavaObjectWhy,
  FindingRule.custom => _own(f.custom?.why, f.custom?.base, (r) => _why(r, f)),
};

String findingFix(FlowFinding f) => _fix(f.rule, f);

String _fix(FindingRule rule, FlowFinding f) => switch (rule) {
  FindingRule.secretKey => t.fdSecretFix,
  FindingRule.tokenElsewhere => t.fdTokenElsewhereFix,
  FindingRule.passwordInUrl => t.fdPasswordUrlFix,
  FindingRule.tokenInUrl => t.fdTokenUrlFix,
  FindingRule.cleartextLogin || FindingRule.cleartext || FindingRule.personalCleartext => t.fdCleartextFix,
  FindingRule.jwtForgeable => t.fdJwtForgeFix,
  FindingRule.jwtLong => t.fdJwtLongFix,
  FindingRule.passwordInResponse => t.fdPasswordAnswerFix,
  FindingRule.clientTrusted => t.fdClientTrustedFix,
  FindingRule.objectId => t.fdObjectIdFix,
  FindingRule.serverError => t.fdServerErrorFix,
  FindingRule.internalAddress => t.fdInternalFix,
  FindingRule.serverVersion => t.fdVersionFix,
  FindingRule.cardNumber => t.fdCardFix,
  FindingRule.personalToTracker => t.fdTrackerFix,
  FindingRule.sharedLogin => t.fdSharedLoginFix,
  FindingRule.personalInUrl => t.fdUrlPersonFix,
  FindingRule.personLookup => t.fdLookupFix,
  FindingRule.databaseLogin => t.fdDatabaseFix,
  FindingRule.serverFile => t.fdServerFileFix,
  FindingRule.javaObject => t.fdJavaObjectFix,
  FindingRule.custom => _own(f.custom?.fix, f.custom?.base, (r) => _fix(r, f)),
};

/// OWASP API Security Top 10 (2023), OWASP MASVS and CWE.
String findingRefs(FlowFinding f) => _refs(f.rule, f);

String _refs(FindingRule rule, FlowFinding f) => switch (rule) {
  FindingRule.secretKey => f.place == FindingPlace.responseBody ? 'OWASP API3 · CWE-200' : 'CWE-798',
  FindingRule.tokenElsewhere => 'CWE-201',
  FindingRule.passwordInUrl => 'CWE-598',
  FindingRule.tokenInUrl => 'OWASP API2 · CWE-598',
  FindingRule.cleartextLogin || FindingRule.cleartext || FindingRule.personalCleartext => 'MASVS-NETWORK-1 · CWE-319',
  FindingRule.jwtForgeable => 'OWASP API2 · CWE-347',
  FindingRule.jwtLong => 'OWASP API2 · CWE-613',
  FindingRule.passwordInResponse => 'OWASP API3 · CWE-200',
  FindingRule.clientTrusted => 'OWASP API3 · CWE-915',
  FindingRule.objectId => 'OWASP API1 · CWE-639',
  FindingRule.serverError => 'OWASP API8 · CWE-209',
  FindingRule.internalAddress || FindingRule.serverVersion => 'OWASP API8 · CWE-200',
  FindingRule.cardNumber => 'OWASP API3 · CWE-359',
  FindingRule.personalToTracker => 'MASVS-PRIVACY-1 · CWE-359',
  FindingRule.sharedLogin => 'OWASP API2 · CWE-798',
  FindingRule.personalInUrl => 'CWE-598',
  FindingRule.personLookup => 'OWASP API1 · CWE-639',
  FindingRule.databaseLogin => 'OWASP API3 · CWE-200',
  FindingRule.serverFile => 'OWASP API8 · CWE-552',
  FindingRule.javaObject => 'CWE-502',
  FindingRule.custom => _own(null, f.custom?.base, (r) => _refs(r, f)),
};

String riskName(RiskLevel l) => switch (l) {
  RiskLevel.high => t.riskHigh,
  RiskLevel.medium => t.riskMedium,
  RiskLevel.low => t.riskLow,
};

/// A secret as it is shown until asked for: its start tells what it is, dots stand for the rest.
String maskedSecret(String s) => '${s.substring(0, s.length >= 24 ? 8 : (s.length >= 12 ? 3 : 0))}••••••••';
