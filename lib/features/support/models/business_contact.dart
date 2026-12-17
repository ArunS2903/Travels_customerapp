import '../../../core/config/app_config.dart';
import '../../../core/constants/company.dart';

/// The official business contact details, from `GET /public/business-contact`.
///
/// The API is the source of truth and is preferred field by field, so an
/// operator can change their support line without shipping an update and a
/// white-labelled build needs no code change at all.
///
/// What the API does not return falls back to [Company]. That matters today
/// rather than in theory: the endpoint answers 404
/// `BUSINESS_CONTACT_NOT_CONFIGURED` until the admin record is filled in, and
/// somebody whose driver has not arrived needs a number on the screen, not an
/// apology. See [BusinessContact.fallback].
class BusinessContact {
  const BusinessContact({
    required this.businessName,
    this.adminContactName,
    this.adminPhone,
    this.adminEmail,
    this.supportPhone,
    this.supportPhoneDisplay,
    this.supportEmail,
    this.whatsappNumber,
    this.address,
    this.websiteUrl,
    this.termsUrl,
    this.privacyUrl,
    this.workingHours,
    this.supportHours,
  });

  /// The operator's published details, for when the API has none.
  ///
  /// Not `const`, because [Company.address] is a joined string rather than a
  /// literal - the address is written a line at a time where a human can
  /// proof-read it.
  factory BusinessContact.fallback() => BusinessContact(
        businessName: Company.name,
        supportPhone: Company.supportPhone,
        supportPhoneDisplay: Company.supportPhoneDisplay,
        supportEmail: Company.supportEmail,
        // Deliberately no `whatsappNumber`. The operator gave a mobile number,
        // not a WhatsApp number, and the two are not the same claim: wa.me on a
        // number that is not registered answers "phone number shared via url is
        // invalid", which is a worse outcome than no WhatsApp button at all.
        // The admin panel's `whatsappNumber` field turns the row on.
        address: Company.address,
      );

  final String businessName;
  final String? adminContactName;
  final String? adminPhone;
  final String? adminEmail;
  final String? supportPhone;

  /// [supportPhone] grouped for reading, when the number is the compiled-in
  /// one. Null for a served number, which is shown exactly as the operator
  /// typed it - we do not know how they want their own number spaced.
  final String? supportPhoneDisplay;

  final String? supportEmail;
  final String? whatsappNumber;
  final String? address;
  final String? websiteUrl;
  final String? termsUrl;
  final String? privacyUrl;
  final String? workingHours;
  final String? supportHours;

  /// Reads the record, filling anything the operator has left blank from
  /// [Company].
  ///
  /// The gap is filled per field rather than all-or-nothing: a record that
  /// names the business and its website but carries no support number should
  /// still put a number on the screen. An empty string counts as absent -
  /// the admin form writes one for a field that was never typed into.
  factory BusinessContact.fromJson(Map<String, dynamic> json) {
    String? value(String key) {
      final raw = json[key];
      if (raw is! String) return null;
      final trimmed = raw.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    final phone = value('supportPhone') ?? value('adminPhone');

    return BusinessContact(
      businessName: value('businessName') ?? AppConfig.appName,
      adminContactName: value('adminContactName'),
      adminPhone: value('adminPhone'),
      adminEmail: value('adminEmail'),
      supportPhone: phone ?? Company.supportPhone,
      // Only the compiled-in number has a spacing we are entitled to choose.
      supportPhoneDisplay: phone == null ? Company.supportPhoneDisplay : null,
      supportEmail:
          value('supportEmail') ?? value('adminEmail') ?? Company.supportEmail,
      whatsappNumber: value('whatsappNumber'),
      address: value('address') ?? Company.address,
      websiteUrl: value('websiteUrl'),
      termsUrl: value('termsUrl'),
      privacyUrl: value('privacyUrl'),
      workingHours: value('workingHours'),
      supportHours: value('supportHours'),
    );
  }

  /// Preferred number for a customer to call. Dial this one.
  String? get callNumber => supportPhone ?? adminPhone;

  /// The same number as it should be read. Show this one.
  String? get callNumberDisplay => supportPhoneDisplay ?? callNumber;

  /// Preferred address for a customer to email.
  String? get emailAddress => supportEmail ?? adminEmail;

  bool get hasPhone => (callNumber ?? '').isNotEmpty;
  bool get hasEmail => (emailAddress ?? '').isNotEmpty;
  bool get hasWhatsapp => (whatsappNumber ?? '').isNotEmpty;
  bool get hasTerms => (termsUrl ?? '').isNotEmpty;
  bool get hasPrivacy => (privacyUrl ?? '').isNotEmpty;
}
