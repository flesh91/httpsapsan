import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart' show Int64List;
import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/findings.dart';
import 'package:netsieve/l10n.dart';
import 'package:netsieve/main.dart';
import 'package:netsieve/screens/findings.dart';
import 'package:netsieve/screens/security_rules.dart';
import 'package:netsieve/src/rust/api/model.dart';
import 'package:netsieve/src/rust/frb_generated.dart';
import 'package:netsieve/theme.dart';
import 'package:netsieve/widgets/common.dart';

class _Core implements RustLibApi {
  String rules = '[]';
  final switches = <String, bool>{};
  List<Finding> findings = [];
  @override
  Future<List<Finding>> crateApiFindingsList() async => findings;

  /// As the core answers, for the mistakes of the tests.
  @override
  RuleFault? crateApiCheckSecurityRule({required String json}) => switch ((jsonDecode(json) as Map)['regex']) {
    'ab(c' => const RuleFault(kind: RuleFaultKind.groupUnclosed, reason: 'unclosed group', at: 3),
    'a{2,1}' => const RuleFault(kind: RuleFaultKind.regex, reason: 'invalid range', at: null),
    _ => null,
  };

  @override
  String crateApiBuiltinRules() => File('../core/src/builtin_rules.json').readAsStringSync();
  @override
  String crateApiRuleSwitches() => jsonEncode(switches);
  @override
  Future<void> crateApiSetRuleEnabled({required String id, required bool enabled}) async => switches[id] = enabled;
  @override
  Future<String> crateApiSecurityRules() async => rules;
  @override
  Future<void> crateApiSetSecurityRules({required String json}) async => rules = json;
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  final core = _Core();
  TestWidgetsFlutterBinding.ensureInitialized();
  RustLib.initMock(api: core);
  setUp(() {
    setLanguage('en');
    core.rules = '[]';
    core.switches.clear();
  });
  Widget app() => MaterialApp(theme: appTheme(Brightness.dark), home: const SecurityRulesScreen());
  Finder sw(String id) => find.byKey(ValueKey('rule-switch-$id'));
  Future<void> search(WidgetTester tester, String text) async {
    if (find.byKey(const ValueKey('rules-search')).evaluate().isEmpty) {
      await tester.tap(find.byKey(const ValueKey('search-button')));
      await tester.pumpAndSettle();
    }
    await tester.enterText(find.byKey(const ValueKey('rules-search')), text);
    await tester.pumpAndSettle();
  }

  final text = File('../core/src/builtin_rules.json').readAsStringSync();

  test('the lists stand in place of their names', () {
    final rules = builtinRules(text);
    final byId = {for (final r in rules) r['id']: r};
    expect(byId.length, rules.length);
    expect(jsonEncode(rules), isNot(contains(r'"$')));
    expect(byId['HS-1302']!['fields'], contains('username'));
    expect(byId['HS-1302']!['values'], contains('mobile'));
    expect(byId['HS-1001']!['regex'], contains('k_live_'));
  });

  test('of the lists of a built-in rule those are offered that the core takes', () {
    final words = ruleWords(text);
    expect(words['HS-1302'], ['fields', 'values', 'value_parts']);
    expect(words['HS-1902'], isEmpty);
    expect(words['HS-1001'], isEmpty);
  });

  List<Map<String, dynamic>> saved() => (jsonDecode(core.rules) as List).cast<Map<String, dynamic>>();
  Future<void> makeOwn(WidgetTester tester, String id) async {
    await search(tester, id);
    await tester.tap(find.descendant(of: find.byType(Card), matching: find.text(id)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byType(FilledButton), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
  }

  test('a finding of a rule with a built-in check says what that check says, unless the rule has its own words', () {
    FlowFinding of(String why, FindingRule? base) => FlowFinding(
      rule: FindingRule.custom,
      level: RiskLevel.high,
      unproven: true,
      subject: 'r1 mobile',
      place: FindingPlace.requestBody,
      text: 'x',
      custom: CustomFinding(title: 'Mine', why: why, fix: '', base: base),
    );
    final f = of('', FindingRule.sharedLogin);
    expect(findingTitle(f), 'Mine');
    expect((findingWhy(f), findingFix(f)), (t.fdSharedLoginWhy, t.fdSharedLoginFix));
    expect(findingRefs(f), contains('CWE-798'));
    expect(findingWhy(of('Because', FindingRule.sharedLogin)), 'Because');
    expect((findingWhy(of('', null)), findingRefs(of('', null))), ('', ''));
  });

  testWidgets("any built-in rule can be the start of one's own", (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    // A pattern alone is taken as a pattern.
    await makeOwn(tester, 'HS-1001');
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(saved().single['regex'], contains('k_live_'));
    expect(saved().single.containsKey('based_on'), isFalse);
    // The built-in one finds the same: it can be turned off right there.
    expect(find.text(t.ruleBuiltinOn('HS-1001')), findsOneWidget);
    await tester.tap(find.text(t.ruleTurnOff));
    await tester.pumpAndSettle();
    expect(core.switches['HS-1001'], isFalse);

    // Fields and conditions are taken as the check itself, with the words that were changed.
    await makeOwn(tester, 'HS-1302');
    expect(find.text(t.ruleBasedOn('HS-1302')), findsOneWidget);
    expect(find.text(t.rulePatternKind), findsNothing);
    await tester.enterText(find.widgetWithText(TextField, 'fields'), 'partner, partnerLogin,');
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    final own = saved().last;
    expect((own['based_on'], own['level'], own['title']), ('HS-1302', 'high', 'One login for every user'));
    expect(own['fields'], ['partner', 'partnerLogin']);
    for (final k in ['values', 'value_parts', 'regex', 'contains', 'places']) {
      expect(own.containsKey(k), isFalse, reason: k);
    }
    // Opened again it has its own words.
    await search(tester, 'partnerLogin');
    await tester.tap(find.text('One login for every user'));
    await tester.pumpAndSettle();
    expect(find.text('partner, partnerLogin'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'fields'), '');
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(saved().last.containsKey('fields'), isFalse);
    expect(saved(), hasLength(2));
  });

  testWidgets('a mistake in a regex is said under it, and the editor stays with what was typed', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.ruleAdd));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, t.ruleTitleLabel), 'Mine');
    await tester.tap(find.text(t.ruleRegex));
    await tester.pumpAndSettle();
    final field = find.widgetWithText(TextField, t.ruleRegex);
    final wrong = find.text(t.regexAt(t.regexGroupUnclosed, 3));
    await tester.enterText(field, 'ab(c');
    await tester.pump(const Duration(milliseconds: 100));
    expect(wrong, findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(wrong, findsOneWidget);
    // Not saved, and nothing is lost.
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(core.rules, '[]');
    expect(find.text('ab(c'), findsOneWidget);
    // As plain text it is no mistake.
    await tester.tap(find.text(t.ruleContains).first);
    await tester.pumpAndSettle();
    expect(wrong, findsNothing);
    await tester.tap(find.text(t.ruleRegex).first);
    await tester.pumpAndSettle();
    expect(wrong, findsOneWidget);
    // Put right it goes at once; saved without a pause it is checked too.
    await tester.enterText(field, 'ab(c)');
    await tester.pump();
    expect(wrong, findsNothing);
    await tester.enterText(field, 'a{2,1}');
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(find.text(t.regexBad('invalid range')), findsOneWidget);
    await tester.enterText(field, 'ab(c)');
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(saved().single['regex'], 'ab(c)');
  });

  testWidgets("one's own rule can be the start of another one", (tester) async {
    core.rules = '[{"id":"mine","title":"My rule","level":"high","contains":"abc"}]';
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('My rule'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const ValueKey('rule-copy')), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const ValueKey('rule-copy')));
    await tester.pumpAndSettle();
    expect(find.text(t.ruleAdd), findsWidgets);
    await tester.enterText(find.widgetWithText(TextField, 'My rule'), 'Another');
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect([for (final r in saved()) r['title']], ['My rule', 'Another']);
    expect(saved()[1]['id'], isNot('mine'));
    expect(saved()[1]['contains'], 'abc');
    expect(jsonEncode(saved()), isNot(contains('_copy')));
  });

  testWidgets('the rules are filtered, sorted, counted and shown by pages', (tester) async {
    tester.view.physicalSize = const Size(900, 14000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    core.rules = '[{"id":"mine","title":"My rule","level":"low","contains":"abc","enabled":false}]';
    final all = builtinRules(text);
    final low = all.where((r) => r['level'] == 'low').length;
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    int shown() => find.byType(Switch).evaluate().length;
    double y(String id) => tester.getTopLeft(sw(id)).dy;
    expect(find.text(t.rulesMine), findsOneWidget);
    expect(find.text(t.rulesCount(0, 1)), findsOneWidget);
    expect(find.text(t.rulesCount(all.length - low, all.length)), findsOneWidget);
    // Twenty at a time, and the user's own one.
    for (var n = 20; n < all.length; n += 20) {
      expect(shown(), n + 1);
      await tester.tap(find.byKey(const ValueKey('rules-more')));
      await tester.pumpAndSettle();
    }
    expect(shown(), all.length + 1);
    expect(find.byKey(const ValueKey('rules-more')), findsNothing);
    // Only those off: the low ones and one's own.
    await tester.tap(find.byKey(const ValueKey('rules-off')));
    await tester.pumpAndSettle();
    expect(shown(), low + 1);
    expect(find.text(t.rulesShown(low, all.length)), findsOneWidget);
    expect(sw('mine'), findsOneWidget);
    // Turned on, it leaves this list.
    await tester.tap(sw('mine'));
    await tester.pumpAndSettle();
    expect(sw('mine'), findsNothing);
    expect(find.text(t.rulesMine), findsNothing);
    await tester.tap(find.byKey(const ValueKey('rules-on')));
    await tester.pumpAndSettle();
    expect(sw('mine'), findsOneWidget);
    expect(shown(), 21);
    // On and medium together.
    await tester.tap(find.byKey(const ValueKey('rules-medium')));
    await tester.pumpAndSettle();
    expect(sw('mine'), findsNothing);
    expect(sw('HS-1101'), findsOneWidget);
    expect(sw('HS-1001'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('rules-medium')));
    await tester.tap(find.byKey(const ValueKey('rules-all')));
    await tester.pumpAndSettle();
    // The order.
    await search(tester, 'HS-1');
    expect(y('HS-1001'), lessThan(y('HS-1002')));
    Future<void> sort(String label) async {
      await tester.tap(find.byKey(const ValueKey('rules-sort')));
      await tester.pumpAndSettle();
      // Its words let the tap through to the item.
      await tester.tap(find.text(label), warnIfMissed: false);
      await tester.pumpAndSettle();
    }

    await sort(t.rulesSortName);
    final first = (all.toList()..sort((a, b) => '${a['title']}'.toLowerCase().compareTo('${b['title']}'.toLowerCase()))).first;
    expect(y('${first['id']}'), lessThan(300));
    await sort(t.rulesSortLevel);
    await search(tester, 'HS-19');
    expect(y('HS-1902'), lessThan(y('HS-1903')));
    expect(y('HS-1901'), lessThan(y('HS-1902')));
  });

  testWidgets('a built-in rule is found by its id, name or field and turned off; a low one is off at first', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await search(tester, 'hs-1302');
    expect(find.byType(Switch), findsOneWidget);
    expect(tester.widget<Switch>(sw('HS-1302')).value, isTrue);
    await tester.tap(sw('HS-1302'));
    await tester.pumpAndSettle();
    expect(core.switches, {'HS-1302': false});
    expect(tester.widget<Switch>(sw('HS-1302')).value, isFalse);
    await search(tester, 'superuser');
    expect(sw('HS-1401'), findsOneWidget);
    await search(tester, 'plain http');
    expect(tester.widget<Switch>(sw('HS-1903')).value, isFalse);
    await search(tester, 'nothing like this');
    expect(find.text(t.noMatches), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('search-button')));
    await tester.pumpAndSettle();
    expect(sw('HS-1001'), findsOneWidget);
  });

  testWidgets("one's own rule is turned off, stays off when edited, and is deleted with an undo", (tester) async {
    core.rules = '[{"id":"mine","title":"My rule","level":"high","contains":"abc"}]';
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(sw('mine'));
    await tester.pumpAndSettle();
    expect(saved().single['enabled'], isFalse);
    await tester.tap(find.text('My rule'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(saved().single['enabled'], isFalse);
    await tester.tap(find.text('My rule'));
    await tester.pumpAndSettle();
    // Asked first: a no leaves the rule, and the editor open.
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text(t.mockDeleteTitle), findsOneWidget);
    await tester.tap(find.text(t.cancel));
    await tester.pumpAndSettle();
    expect(saved(), hasLength(1));
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rule-delete-yes')));
    await tester.pumpAndSettle();
    expect(core.rules, '[]');
    // With none of one's own there is no header for them.
    expect(find.text(t.rulesMine), findsNothing);
    expect(find.text(t.rulesNoneText), findsOneWidget);
    await tester.tap(find.text(t.undo));
    await tester.pumpAndSettle();
    expect(saved().single['id'], 'mine');
  });

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  Future<void> addNew(WidgetTester tester, {String title = 'Mine', String? host}) async {
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, t.ruleTitleLabel), title);
    await tester.enterText(find.widgetWithText(TextField, t.ruleContains), 'abc');
    if (host != null) {
      await tester.scrollUntilVisible(find.widgetWithText(TextField, t.ruleHost), 200, scrollable: find.byType(Scrollable).first);
      await tester.enterText(find.widgetWithText(TextField, t.ruleHost), host);
    }
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
  }

  testWidgets('Back from the editor asks when something was changed, and only then', (tester) async {
    core.rules = '[{"id":"mine","title":"My rule","level":"high","contains":"abc"}]';
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final editor = find.byType(RuleEditScreen);
    final ask = find.text(t.leaveEditTitle);
    await tester.tap(find.text('My rule'));
    await tester.pumpAndSettle();
    await back(tester);
    expect(editor, findsNothing);
    await tester.tap(find.text('My rule'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'My rule'), 'Renamed');
    await tester.pump();
    await back(tester);
    expect(ask, findsOneWidget);
    await tester.tap(find.text(t.leaveEditStay));
    await tester.pumpAndSettle();
    expect(find.text('Renamed'), findsOneWidget);
    // As it was: nothing to ask about.
    await tester.enterText(find.widgetWithText(TextField, 'Renamed'), 'My rule');
    await tester.tap(find.text(t.riskLow));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(ask, findsOneWidget);
    await tester.tap(find.text(t.leaveEditLeave));
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    expect(saved().single['level'], 'high');
  });

  testWidgets('a copy of a rule changed and not saved asks as well', (tester) async {
    core.rules = '[{"id":"mine","title":"My rule","level":"high","contains":"abc"}]';
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('My rule'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'My rule'), 'Another');
    await tester.scrollUntilVisible(find.byKey(const ValueKey('rule-copy')), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const ValueKey('rule-copy')));
    await tester.pumpAndSettle();
    await back(tester);
    expect(find.text(t.leaveEditTitle), findsOneWidget);
  });

  testWidgets('Back closes the search of the rules first', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) => TextButton(
      onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => const SecurityRulesScreen())),
      child: const Text('open'),
    ))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await search(tester, 'username');
    await back(tester);
    expect(find.byKey(const ValueKey('rules-search')), findsNothing);
    expect(sw('HS-1001'), findsOneWidget);
    await back(tester);
    expect(find.byType(SecurityRulesScreen), findsNothing);
  });

  testWidgets('a new rule is seen though a chip or the search would hide it', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rules-off')));
    await tester.pumpAndSettle();
    await addNew(tester);
    expect(find.text('Mine'), findsOneWidget);
    // One that the filter leaves keeps the filter.
    await tester.tap(find.byKey(const ValueKey('rules-on')));
    await tester.pumpAndSettle();
    await addNew(tester, title: 'Second');
    expect(find.text('Second'), findsOneWidget);
    expect(tester.widget<QuickChip>(find.byKey(const ValueKey('rules-on'))).on, isTrue);
    await search(tester, 'username');
    await addNew(tester, title: 'Third');
    expect(find.text('Third'), findsOneWidget);
    expect(find.byKey(const ValueKey('rules-search')), findsNothing);
  });

  testWidgets('the note of a deleted rule goes by itself', (tester) async {
    core.rules = '[{"id":"mine","title":"My rule","level":"high","contains":"abc"}]';
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('My rule'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rule-delete-yes')));
    await tester.pumpAndSettle();
    expect(find.text(t.ruleDeleted), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text(t.ruleDeleted), findsNothing);
  });

  test('of a pasted address the name of the host is left', () {
    final (:hosts, :bad) = nameHosts('https://Bank.example.com/login, *.a.com:443 b.com\nb.com:80 [2001:db8::1]:443 api.*\nне-хост');
    expect(hosts, ['bank.example.com', '*.a.com', 'b.com', '2001:db8::1', 'api.*']);
    expect(bad, ['не-хост']);
  });

  testWidgets('a rule takes several hosts, each with its port, whatever was pasted', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await addNew(tester, host: 'https://api.example.com/v1?x=1');
    expect(saved().single['host'], 'api.example.com');
    await addNew(tester, host: 'https://A.com:8801/x b.com');
    expect(saved().last['host'], 'a.com:8801, b.com');
    await addNew(tester, host: 'a.com, не-хост');
    expect(find.text(t.hostInvalid('не-хост')), findsOneWidget);
    expect(find.byType(RuleEditScreen), findsOneWidget);
    expect(saved(), hasLength(2));
  });

  testWidgets('a change of the name keeps the hosts and the port of a rule', (tester) async {
    core.rules = '[{"id":"mine","title":"My rule","level":"high","contains":"abc","host":"a.com:8801, b.com"}]';
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('My rule'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, t.ruleTitleLabel), 'Other');
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect((saved().single['title'], saved().single['host']), ('Other', 'a.com:8801, b.com'));
  });

  testWidgets('a new rule after a long list of others is on the screen', (tester) async {
    core.rules = jsonEncode([
      for (var i = 1; i <= 45; i++) {'id': 'r$i', 'title': 'Rule $i', 'level': 'low', 'contains': 'x'},
    ]);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await addNew(tester);
    expect(find.text('Mine').hitTestable(), findsOneWidget);
    // From below it as well.
    await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
    await tester.pumpAndSettle();
    await addNew(tester, title: 'Second');
    expect(find.text('Second').hitTestable(), findsOneWidget);
  });

  testWidgets('an export or a file that failed is said', (tester) async {
    core.rules = '[{"id":"mine","title":"My rule","level":"high","contains":"abc"}]';
    final host = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('netsieve/host');
    host.setMockMethodCallHandler(channel, (call) async => throw PlatformException(code: 'save', message: 'No space left on device'));
    addTearDown(() => host.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(t.rulesExport));
    await tester.pumpAndSettle();
    expect(find.text('No space left on device'), findsOneWidget);
    await tester.tap(find.byTooltip(t.rulesImport));
    await tester.pumpAndSettle();
    expect(find.text(t.fileReadFailed), findsOneWidget);
  });

  testWidgets('the names of the levels stay on one line on a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final code in ['uk', 'fr', 'de', 'tr']) {
      setLanguage(code);
      await tester.pumpWidget(MaterialApp(theme: appTheme(Brightness.light), home: RuleEditScreen(key: ValueKey(code))));
      await tester.pumpAndSettle();
      for (final label in [t.riskLow, t.riskMedium, t.riskHigh, t.ruleRegex]) {
        final text = find.descendant(of: find.bySubtype<SegmentedButton>(), matching: find.text(label));
        final box = tester.renderObject<RenderParagraph>(text);
        expect(box.size.height, lessThan(box.getMinIntrinsicHeight(double.infinity) + 1), reason: '$code $label');
      }
    }
  });

  testWidgets('the findings marked false are open from here', (tester) async {
    addTearDown(() => capture.findings = const []);
    Finding finding(FindingVerdict? v) => Finding(
      key: 'k', group: 'k', method: 'GET', host: 'api.example.com', path: '/', verdict: v, flows: Int64List.fromList([1]), lastMs: 1,
      found: const FlowFinding(rule: FindingRule.cleartext, level: RiskLevel.low, unproven: false, subject: '', place: FindingPlace.url, text: 'x'),
    );
    capture.findings = [finding(null)];
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rules-false')), findsNothing);
    core.findings = capture.findings = [finding(FindingVerdict.falsePositive)];
    capture.filterChanged();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rules-false')));
    await tester.pumpAndSettle();
    expect(find.byType(FindingsScreen), findsOneWidget);
    expect(find.text(t.fdCleartext), findsOneWidget);
  });

  testWidgets('a rule added on the web page meanwhile is not lost by a change here', (tester) async {
    core.rules = '[{"id":"mine","title":"My rule","level":"high","contains":"abc"}]';
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    core.rules = '[{"id":"web","title":"From the web","level":"low","contains":"x"},{"id":"mine","title":"My rule","level":"high","contains":"abc"}]';
    await tester.tap(sw('mine'));
    await tester.pumpAndSettle();
    expect([for (final r in saved()) (r['id'], r['enabled'])], [('web', null), ('mine', false)]);
    expect(find.text('From the web'), findsOneWidget);
    await tester.tap(find.text('My rule'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rule-delete-yes')));
    await tester.pumpAndSettle();
    expect(saved().map((r) => r['id']), ['web']);
    await tester.tap(find.text(t.undo));
    await tester.pumpAndSettle();
    expect(saved().map((r) => r['id']), ['web', 'mine']);
  });

  testWidgets('changes made on the web page are shown, and an edit here keeps them', (tester) async {
    core.rules = '[{"id":"mine","title":"My rule","level":"high","contains":"abc"}]';
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    // As the core writes it: with the switch.
    core.rules = '[{"id":"mine","title":"Renamed","level":"high","contains":"abc","enabled":true}]';
    core.switches['HS-1001'] = false;
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Renamed'), findsOneWidget);
    await tester.tap(find.text('Renamed'));
    await tester.pumpAndSettle();
    core.rules = '[{"id":"mine","title":"Renamed","level":"high","regex":"ab+c","enabled":false}]';
    await tester.enterText(find.widgetWithText(TextField, 'Renamed'), 'Mine again');
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    final r = saved().single;
    expect((r['title'], r['regex'], r['contains'] ?? '', r['enabled']), ('Mine again', 'ab+c', '', false));
  });

  testWidgets('the list fits a narrow screen in every language at a large text size', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final code in ['en', 'uk', 'ru', 'de', 'es', 'fr', 'pl', 'tr', 'id', 'pt']) {
      setLanguage(code);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(320, 700), textScaler: TextScaler.linear(2)),
          child: MaterialApp(
            useInheritedMediaQuery: true,
            theme: appTheme(Brightness.light),
            home: SecurityRulesScreen(key: ValueKey(code)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: code);
    }
  });
}
