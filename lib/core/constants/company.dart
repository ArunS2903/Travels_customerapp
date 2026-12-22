/// The operator's own details, as they gave them.
///
/// These are a **fallback, not the source of truth**. Everything here is also
/// served by `GET /public/business-contact` once the operator fills the record
/// in from the admin panel, and [BusinessContact.fromJson] prefers the API for
/// every field it returns. They are compiled in only because that endpoint
/// currently answers 404 `BUSINESS_CONTACT_NOT_CONFIGURED`, and a travel app
/// that cannot tell a customer how to reach a human is worse than one carrying
/// a copy of the number. Fill the admin record in and nothing here is read.
///
/// The website keeps the same table in `customer-web/src/lib/company.js`; the
/// two are deliberately identical, so a customer who calls the number on the
/// site reaches the same desk as one who calls it in the app. Change both.
class Company {
  const Company._();

  /// The operator's trading name, for the rare frame before the server's own
  /// `businessName` has arrived.
  static const String name = 'PP Track';

  static const String tagline = 'Travel Smart... Travel Safe...';

  /// The registered office, one line per line as it is written on paper.
  static const List<String> addressLines = [
    '2/235/D, Melasothoorani West Street',
    'Near Sakkarakkottai Railway Gate',
    'Collectorate PO',
    'Ramanathapuram \u2013 623503',
  ];

  /// The same address as a single string, which is what the API field and the
  /// maps intent both expect.
  static final String address = addressLines.join(', ');

  /// E.164, for a `tel:` intent - a dialler cannot act on a prettified number,
  /// and `Uri(scheme: 'tel')` percent-encodes the spaces in one.
  static const String supportPhone = '+917092442440';

  /// The same number grouped for reading. Shown, never dialled.
  static const String supportPhoneDisplay = '+91 70924 42440';

  static const String supportEmail = 'pptrack2026@gmail.com';
}
