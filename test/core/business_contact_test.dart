import 'package:customer_app/core/constants/company.dart';
import 'package:customer_app/features/support/models/business_contact.dart';
import 'package:flutter_test/flutter_test.dart';

/// The support screen's promise: there is always a number on it.
///
/// `GET /public/business-contact` answers 404 until the operator fills the
/// admin record in, and a customer who opens support has something wrong with
/// their trip. These cover the two halves of that - what shows with no record
/// at all, and that a record which does exist is not overwritten by the
/// compiled-in copy.
void main() {
  group('BusinessContact.fallback', () {
    test('carries the operator\'s published phone, email and address', () {
      final contact = BusinessContact.fallback();

      expect(contact.hasPhone, isTrue);
      expect(contact.hasEmail, isTrue);
      expect(contact.callNumber, Company.supportPhone);
      expect(contact.emailAddress, Company.supportEmail);
      expect(contact.address, contains('Ramanathapuram'));
    });

    test('dials an unseparated number and shows a grouped one', () {
      final contact = BusinessContact.fallback();

      // A `tel:` URI percent-encodes a space, which some diallers refuse.
      expect(contact.callNumber, isNot(contains(' ')));
      expect(contact.callNumberDisplay, Company.supportPhoneDisplay);
      // Both are the same number once the grouping is stripped.
      expect(
        contact.callNumberDisplay!.replaceAll(' ', ''),
        contact.callNumber,
      );
    });

    test('claims no WhatsApp, because a mobile number is not that claim', () {
      expect(BusinessContact.fallback().hasWhatsapp, isFalse);
    });
  });

  group('BusinessContact.fromJson', () {
    test('prefers every value the operator has published', () {
      final contact = BusinessContact.fromJson(const {
        'businessName': 'PP Track Travels',
        'supportPhone': '+919000000001',
        'supportEmail': 'desk@example.com',
        'address': '1 Example Road, Madurai',
        'whatsappNumber': '+919000000002',
        'supportHours': '6am - 11pm',
      });

      expect(contact.businessName, 'PP Track Travels');
      expect(contact.callNumber, '+919000000001');
      expect(contact.emailAddress, 'desk@example.com');
      expect(contact.address, '1 Example Road, Madurai');
      expect(contact.whatsappNumber, '+919000000002');
      expect(contact.supportHours, '6am - 11pm');
      // A served number is shown as the operator typed it, not re-spaced.
      expect(contact.callNumberDisplay, '+919000000001');
    });

    test('fills a blank field without discarding the ones that are set', () {
      // The admin form writes an empty string for a field never typed into,
      // which is why an empty string has to count as absent.
      final contact = BusinessContact.fromJson(const {
        'businessName': 'PP Track Travels',
        'supportPhone': '   ',
        'supportEmail': '',
        'websiteUrl': 'https://example.com',
      });

      expect(contact.businessName, 'PP Track Travels');
      expect(contact.websiteUrl, 'https://example.com');
      expect(contact.callNumber, Company.supportPhone);
      expect(contact.emailAddress, Company.supportEmail);
      expect(contact.callNumberDisplay, Company.supportPhoneDisplay);
    });

    test('falls back to the admin contact before the compiled-in one', () {
      final contact = BusinessContact.fromJson(const {
        'businessName': 'PP Track Travels',
        'adminPhone': '+919000000003',
        'adminEmail': 'admin@example.com',
      });

      expect(contact.callNumber, '+919000000003');
      expect(contact.emailAddress, 'admin@example.com');
      expect(contact.callNumberDisplay, '+919000000003');
    });

    test('an empty record still yields something to ring', () {
      final contact = BusinessContact.fromJson(const {});

      expect(contact.hasPhone, isTrue);
      expect(contact.hasEmail, isTrue);
      expect(contact.address, Company.address);
    });
  });
}
