import 'package:flutter_test/flutter_test.dart';
import 'package:netsieve/widgets/xml.dart';

void main() {
  test('minified SOAP is parsed and indented', () {
    const soap = '<?xml version="1.0" encoding="utf-8"?><soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/"><soap:Body><GetBooksResponse xmlns="http://tempuri.org/"><GetBooksResult><Item id="7" active="true"><Name>Казки &amp; вірші</Name><Price>99.90</Price><Note><![CDATA[a < b]]></Note><Empty/></Item></GetBooksResult></GetBooksResponse></soap:Body></soap:Envelope>';
    final nodes = parseXml(soap)!;
    expect(nodes.first, isA<XmlDecl>());
    final env = nodes[1] as XmlElement;
    expect(env.name, 'soap:Envelope');
    final pretty = prettyXml(nodes);
    expect(pretty, contains('\n  <soap:Body>'));
    expect(pretty, contains('<Name>Казки &amp; вірші</Name>'));
    expect(pretty, contains('<Price>99.90</Price>'));
    expect(pretty, contains('<Empty/>'));
    final item = (((env.children.first as XmlElement).children.first as XmlElement).children.first as XmlElement).children.first as XmlElement;
    expect(item.attributes, [('id', '7'), ('active', 'true')]);
    expect((item.children.first as XmlElement).simpleText, 'Казки & вірші');
  });

  test('escaped XML inside a value is shown as XML', () {
    const asmx = '<?xml version="1.0" encoding="utf-8"?><string xmlns="urn:example:loyalty">&lt;xml Error="0" Card="1000001" Balance="12.50" Name="Тест" /&gt;</string>';
    final nodes = parseXml(asmx)!;
    final s = nodes[1] as XmlElement;
    final inner = nestedXml(s.simpleText!)!;
    expect((inner.first as XmlElement).attributes.length, 4);
    final pretty = prettyXml(nodes);
    expect(pretty, contains('<string xmlns="urn:example:loyalty">\n  <xml\n'));
    expect(pretty, contains('Balance="12.50"'));
  });

  test('not XML', () {
    expect(parseXml('hello <b>'), isNull);
    expect(parseXml('plain text'), isNull);
  });
}
