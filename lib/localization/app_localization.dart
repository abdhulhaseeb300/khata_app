class AppLocalizations {
  final bool isUrdu;

  AppLocalizations(this.isUrdu);

  // General & Currency
  String currency(double amount) => isUrdu ? '${amount.toStringAsFixed(0)} روپے' : 'Rs. ${amount.toStringAsFixed(0)}';

  // Home Screen
  String get shopTitle => isUrdu ? 'دکان کا کھاتا ریکارڈ' : 'Shop Dues Record';
  String get totalDues => isUrdu ? 'کل بقایا جات:' : 'Total Dues :';
  String get noCustomers => isUrdu ? 'کوئی گاہک شامل نہیں کیا گیا' : 'No customers added yet.';

  // Add Customer Screen
  String get addCustomer => isUrdu ? 'گاہک شامل کریں' : 'Add Customer';
  String get customerName => isUrdu ? 'گاہک کا نام' : 'Customer Name';
  String get city => isUrdu ? 'شہر' : 'City';
  String get area => isUrdu ? 'علاقہ' : 'Area';
  String get description => isUrdu ? 'تفصیل' : 'Description';
  String get phoneNumber => isUrdu ? 'فون نمبر' : 'Phone Number';
  String get saveCustomer => isUrdu ? 'گاہک محفوظ کریں' : 'Save Customer';

  // Customer Detail Screen
  String get currentBalance => isUrdu ? 'موجودہ بقایا:' : 'Current Balance:';
  String get noTransactions => isUrdu ? 'کوئی لین دین درج نہیں کیا گیا' : 'No transactions recorded yet.';
  String get gaveCredit => isUrdu ? 'اودھار دیا (-)' : 'Gave Credit (-)';
  String get gotPaid => isUrdu ? 'رقم وصول ہوئی (+)' : 'Got Paid (+)';
  String get creditLabel => isUrdu ? 'اودھار' : 'Credit';
  String get paymentLabel => isUrdu ? 'ادائیگی' : 'Payment';

  // Transaction Dialog
  String get giveCreditTitle => isUrdu ? 'اودھار سامان دیں' : 'Give Items (Credit)';
  String get receivePaymentTitle => isUrdu ? 'رقم وصول کریں' : 'Receive Payment';
  String get amount => isUrdu ? 'رقم (روپے)' : 'Amount';
  String get noteDetails => isUrdu ? 'نوٹ / سامان کی تفصیل' : 'Note/Item Details';
  String get cancel => isUrdu ? 'منسوخ کریں' : 'Cancel';
  String get save => isUrdu ? 'محفوظ کریں' : 'Save';

  // Drawer
  String get drawerHeaderTitle => isUrdu ? 'دکان کا کھاتا' : 'Shop Dues Ledger';
  String get drawerHeaderSub => isUrdu ? 'گاہک کریڈٹ مینیجر' : 'Customer Credit Manager';
  String get switchToEnglish => isUrdu ? 'انگریزی میں تبدیل کریں (English)' : 'اردو میں تبدیل کریں (Urdu)';
}