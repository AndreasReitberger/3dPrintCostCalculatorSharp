import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import '../json.dart';

/// A postal address of a customer. Mirrors `Address`.
@immutable
class Address {
  const Address({
    required this.id,
    this.supplement = '',
    this.street = '',
    this.zip = '',
    this.city = '',
    this.countryCode = '',
  });

  factory Address.fromJson(Json json) {
    final j = camelCaseKeys(json);
    return Address(
      id: readId(j, 'id'),
      supplement: readString(j, 'supplement'),
      street: readString(j, 'street'),
      zip: readString(j, 'zip'),
      city: readString(j, 'city'),
      countryCode: readString(j, 'countryCode'),
    );
  }

  final String id;

  /// Second address line, e.g. a department or c/o.
  final String supplement;
  final String street;
  final String zip;
  final String city;

  /// ISO 3166-1 alpha-2 code, e.g. `DE`.
  final String countryCode;

  bool get isEmpty => supplement.isEmpty && street.isEmpty && zip.isEmpty && city.isEmpty && countryCode.isEmpty;

  /// The address as lines, like `Customer3d.GetAddress` in C#: street,
  /// supplement (if any), zip and city, country code.
  String get formatted => [street, if (supplement.isNotEmpty) supplement, '$zip $city', countryCode].join('\n');

  Address copyWith({String? supplement, String? street, String? zip, String? city, String? countryCode}) => Address(
    id: id,
    supplement: supplement ?? this.supplement,
    street: street ?? this.street,
    zip: zip ?? this.zip,
    city: city ?? this.city,
    countryCode: countryCode ?? this.countryCode,
  );

  Json toJson() => {
    'id': id,
    'supplement': supplement,
    'street': street,
    'zip': zip,
    'city': city,
    'countryCode': countryCode,
  };

  @override
  bool operator ==(Object other) => other is Address && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// The contact person at a customer. Mirrors `ContactPerson`.
@immutable
class ContactPerson {
  const ContactPerson({
    required this.id,
    this.salutation = '',
    this.firstName = '',
    this.lastName = '',
    this.email = '',
    this.phoneNumber = '',
    this.showOnDocuments = true,
  });

  factory ContactPerson.fromJson(Json json) {
    final j = camelCaseKeys(json);
    return ContactPerson(
      id: readId(j, 'id'),
      salutation: readString(j, 'salutation'),
      firstName: readString(j, 'firstName'),
      lastName: readString(j, 'lastName'),
      email: readString(j, 'email'),
      phoneNumber: readString(j, 'phoneNumber'),
      showOnDocuments: readBool(j, 'showOnDocuments', true),
    );
  }

  final String id;
  final String salutation;
  final String firstName;
  final String lastName;
  final String email;
  final String phoneNumber;

  /// Whether quotes and invoices name this person.
  final bool showOnDocuments;

  bool get isEmpty =>
      salutation.isEmpty && firstName.isEmpty && lastName.isEmpty && email.isEmpty && phoneNumber.isEmpty;

  ContactPerson copyWith({
    String? salutation,
    String? firstName,
    String? lastName,
    String? email,
    String? phoneNumber,
    bool? showOnDocuments,
  }) => ContactPerson(
    id: id,
    salutation: salutation ?? this.salutation,
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    email: email ?? this.email,
    phoneNumber: phoneNumber ?? this.phoneNumber,
    showOnDocuments: showOnDocuments ?? this.showOnDocuments,
  );

  Json toJson() => {
    'id': id,
    'salutation': salutation,
    'firstName': firstName,
    'lastName': lastName,
    'email': email,
    'phoneNumber': phoneNumber,
    'showOnDocuments': showOnDocuments,
  };

  @override
  bool operator ==(Object other) => other is ContactPerson && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// An e-mail address of a customer. Mirrors `Email`.
@immutable
class Email {
  const Email({required this.id, this.emailAddress = ''});

  factory Email.fromJson(Json json) {
    final j = camelCaseKeys(json);
    return Email(id: readId(j, 'id'), emailAddress: readString(j, 'emailAddress'));
  }

  final String id;
  final String emailAddress;

  Email copyWith({String? emailAddress}) => Email(id: id, emailAddress: emailAddress ?? this.emailAddress);

  Json toJson() => {'id': id, 'emailAddress': emailAddress};

  @override
  bool operator ==(Object other) => other is Email && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// A phone number of a customer. Mirrors `PhoneNumber`.
@immutable
class PhoneNumber {
  const PhoneNumber({required this.id, this.phone = ''});

  factory PhoneNumber.fromJson(Json json) {
    final j = camelCaseKeys(json);
    return PhoneNumber(id: readId(j, 'id'), phone: readString(j, 'phone'));
  }

  final String id;
  final String phone;

  PhoneNumber copyWith({String? phone}) => PhoneNumber(id: id, phone: phone ?? this.phone);

  Json toJson() => {'id': id, 'phone': phone};

  @override
  bool operator ==(Object other) => other is PhoneNumber && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// A customer, a company or a private person. Mirrors `Customer3d`.
@immutable
class Customer3d {
  const Customer3d({
    required this.id,
    this.customerId = '',
    this.isCompany = false,
    this.salutation = '',
    this.name = '',
    this.lastName = '',
    this.vat = '',
    this.contactPerson,
    this.addresses = const [],
    this.emailAddresses = const [],
    this.phoneNumbers = const [],
    this.handler = '',
    this.externalIds = const {},
    this.calculationProfileId,
  });

  /// Reads the camelCase JSON of this package and the PascalCase JSON that
  /// the C# library writes.
  factory Customer3d.fromJson(Json json) {
    final j = camelCaseKeys(json);
    final contact = readObject(j, 'contactPerson');
    final ids = j['externalIds'];
    final profile = j['calculationProfileId'];
    return Customer3d(
      id: readId(j, 'id'),
      customerId: readString(j, 'customerId'),
      isCompany: readBool(j, 'isCompany'),
      salutation: readString(j, 'salutation'),
      name: readString(j, 'name'),
      lastName: readString(j, 'lastName'),
      vat: readString(j, 'vat'),
      contactPerson: contact == null ? null : ContactPerson.fromJson(contact),
      addresses: readList(j, 'addresses', Address.fromJson),
      emailAddresses: readList(j, 'emailAddresses', Email.fromJson),
      phoneNumbers: readList(j, 'phoneNumbers', PhoneNumber.fromJson),
      handler: readString(j, 'handler'),
      externalIds: ids is Map<String, Object?>
          ? Map.unmodifiable({
              for (final e in ids.entries)
                if (e.value is String) e.key: e.value! as String,
            })
          : const {},
      calculationProfileId: profile is String && profile.isNotEmpty && profile != emptyId ? profile : null,
    );
  }

  final String id;

  /// The customer number shown to the user (C# `CustomerId`).
  final String customerId;
  final bool isCompany;
  final String salutation;

  /// Company name, or first name of a person.
  final String name;

  /// Last name of a person; empty for companies.
  final String lastName;

  /// VAT identification number.
  final String vat;
  final ContactPerson? contactPerson;
  final List<Address> addresses;
  final List<Email> emailAddresses;
  final List<PhoneNumber> phoneNumbers;

  /// Free text of the C# library, kept for compatibility. New integrations
  /// use [externalIds].
  final String handler;

  /// Ids of this customer in other systems, by system, e.g.
  /// `{'lexware': '<uuid>'}`.
  final Map<String, String> externalIds;

  /// The calculation profile used for this customer by default.
  final String? calculationProfileId;

  /// Like C# `FullName`: the company name, or `last name, first name`.
  String get fullName {
    if (isCompany || lastName.isEmpty) return name;
    if (name.isEmpty) return lastName;
    return '$lastName, $name';
  }

  /// The first address as text (C# `MainAddress`), empty without addresses.
  String get mainAddress => addressText(0);

  /// The address at [index] (or the last one) as text, like C# `GetAddress`.
  String addressText([int index = 0]) {
    if (addresses.isEmpty) return '';
    final i = index < addresses.length ? index : addresses.length - 1;
    return addresses[i].formatted;
  }

  Customer3d copyWith({
    String? customerId,
    bool? isCompany,
    String? salutation,
    String? name,
    String? lastName,
    String? vat,
    ContactPerson? Function()? contactPerson,
    List<Address>? addresses,
    List<Email>? emailAddresses,
    List<PhoneNumber>? phoneNumbers,
    String? handler,
    Map<String, String>? externalIds,
    String? Function()? calculationProfileId,
  }) => Customer3d(
    id: id,
    customerId: customerId ?? this.customerId,
    isCompany: isCompany ?? this.isCompany,
    salutation: salutation ?? this.salutation,
    name: name ?? this.name,
    lastName: lastName ?? this.lastName,
    vat: vat ?? this.vat,
    contactPerson: contactPerson != null ? contactPerson() : this.contactPerson,
    addresses: addresses ?? this.addresses,
    emailAddresses: emailAddresses ?? this.emailAddresses,
    phoneNumbers: phoneNumbers ?? this.phoneNumbers,
    handler: handler ?? this.handler,
    externalIds: externalIds ?? this.externalIds,
    calculationProfileId: calculationProfileId != null ? calculationProfileId() : this.calculationProfileId,
  );

  Json toJson() => {
    'id': id,
    'customerId': customerId,
    'isCompany': isCompany,
    'salutation': salutation,
    'name': name,
    'lastName': lastName,
    'vat': vat,
    if (contactPerson != null) 'contactPerson': contactPerson!.toJson(),
    'addresses': [for (final a in addresses) a.toJson()],
    'emailAddresses': [for (final e in emailAddresses) e.toJson()],
    'phoneNumbers': [for (final p in phoneNumbers) p.toJson()],
    'handler': handler,
    if (externalIds.isNotEmpty) 'externalIds': externalIds,
    if (calculationProfileId != null) 'calculationProfileId': calculationProfileId,
  };

  /// Whether all fields, not only the id, are the same.
  bool sameContent(Customer3d other) => const DeepCollectionEquality().equals(toJson(), other.toJson());

  @override
  bool operator ==(Object other) => other is Customer3d && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
