import 'dart:convert';
import 'dart:io';

import 'package:print3d_core/print3d_core.dart';
import 'package:test/test.dart';

const _full = Customer3d(
  id: 'c1',
  customerId: 'K-1',
  isCompany: true,
  salutation: 'Firma',
  name: 'Muster GmbH',
  vat: 'DE1',
  contactPerson: ContactPerson(
    id: 'p1',
    firstName: 'Erika',
    lastName: 'Mustermann',
    email: 'erika@example.com',
    showOnDocuments: false,
  ),
  addresses: [Address(id: 'a1', street: 'Hauptstr. 1', zip: '10115', city: 'Berlin', countryCode: 'DE')],
  emailAddresses: [Email(id: 'e1', emailAddress: 'info@example.com')],
  phoneNumbers: [PhoneNumber(id: 't1', phone: '+49 30 1')],
  handler: 'legacy',
  externalIds: {'lexware': 'abc'},
  calculationProfileId: 'profile',
);

void main() {
  test('JSON round trip keeps every field', () {
    final json = jsonDecode(jsonEncode(_full.toJson())) as Map<String, Object?>;
    final back = Customer3d.fromJson(json);
    expect(back.sameContent(_full), isTrue);
    expect(back.toJson(), _full.toJson());
    expect(back.contactPerson?.showOnDocuments, isFalse);
    expect(back.externalIds, {'lexware': 'abc'});
  });

  test('reads a customer written by the C# library', () {
    final file = File('test/parity/customer_csharp.json');
    final c = Customer3d.fromJson(jsonDecode(file.readAsStringSync()) as Map<String, Object?>);

    expect(c.id, '00000000-0000-4000-8000-0000000000c1');
    expect(c.customerId, 'K-1001');
    expect(c.isCompany, isTrue);
    expect(c.name, 'Muster GmbH');
    expect(c.vat, 'DE123456789');
    expect(c.handler, 'lexware:4711');
    expect(c.externalIds, isEmpty);
    expect(c.calculationProfileId, isNull);

    final p = c.contactPerson!;
    expect([p.salutation, p.firstName, p.lastName], ['Frau', 'Erika', 'Mustermann']);
    expect(p.email, 'erika@example.com');
    expect(p.phoneNumber, '+49 30 123456');
    expect(p.showOnDocuments, isFalse);

    expect(c.addresses.map((a) => a.city), ['Berlin', 'Zürich']);
    expect(c.addresses.first.supplement, 'Gebäude B');
    expect(c.emailAddresses.single.emailAddress, 'info@example.com');
    expect(c.phoneNumbers.single.phone, '+49 30 654321');

    // C# GetAddress(0)
    expect(c.mainAddress, 'Hauptstraße 1\nGebäude B\n10115 Berlin\nDE');
    expect(c.addressText(5), 'Bahnhofstrasse 5\n8001 Zürich\nCH');
  });

  test('fullName like C#', () {
    expect(const Customer3d(id: 'x', isCompany: true, name: 'ACME').fullName, 'ACME');
    expect(const Customer3d(id: 'x', name: 'Max', lastName: 'Muster').fullName, 'Muster, Max');
    expect(const Customer3d(id: 'x', name: 'Max').fullName, 'Max');
    expect(const Customer3d(id: 'x').mainAddress, '');
  });

  test('camelCase keys win over PascalCase keys', () {
    final c = Customer3d.fromJson({'id': 'x', 'name': 'camel', 'Name': 'Pascal'});
    expect(c.name, 'camel');
  });

  test('copyWith changes only the given fields', () {
    final c = _full.copyWith(name: 'Neu', contactPerson: () => null);
    expect(c.id, 'c1');
    expect(c.name, 'Neu');
    expect(c.contactPerson, isNull);
    expect(c.vat, 'DE1');
    expect(c.toJson().containsKey('contactPerson'), isFalse);
  });
}
