import 'package:flutter/material.dart';

import '../models/spend_category.dart';
import '../models/transaction_type.dart';

/// Lightweight Arabic/English strings for SmartSpend.
/// Arabic is the default (RTL), and the app name always stays "SmartSpend".
class AppStrings {
  const AppStrings(this.locale);

  final Locale locale;

  bool get isArabic => locale.languageCode == 'ar';

  static AppStrings of(BuildContext context) {
    return Localizations.of<AppStrings>(context, AppStrings) ??
        const AppStrings(Locale('en'));
  }

  String _t(String ar, String en) => isArabic ? ar : en;

  // ---------------------------------------------------------------------------
  // Brand & Navigation (Brand name stays "SmartSpend" in both languages)
  // ---------------------------------------------------------------------------

  String get appName => 'SmartSpend';
  String get tagline =>
      _t('مصروفك أوضح، وقرارك أسهل.', 'Your spending, crystal clear.');
  String get navDashboard => _t('الرئيسية', 'Home');
  String get navTransactions => _t('المعاملات', 'Transactions');
  String get navAi => _t('إضافة ذكية', 'AI Add');
  String get navInsights => _t('تحليلات', 'Insights');
  String get languageTooltip => _t('تغيير اللغة', 'Change language');
  String get themeTooltip => _t('تبديل المظهر', 'Toggle theme');
  String get close => _t('إغلاق', 'Close');

  // ---------------------------------------------------------------------------
  // Shared actions & states
  // ---------------------------------------------------------------------------

  String get retry => _t('جرّب تاني', 'Try again');
  String get loading => _t('جاري التحميل...', 'Loading...');
  String get errorTitle => _t('حصلت مشكلة', 'Something went wrong');
  String get errorBody => _t(
        'مقدرناش نحمل البيانات. جرّب تاني.',
        'Could not load data. Please try again.',
      );
  String get cancel => _t('إلغاء', 'Cancel');
  String get delete => _t('حذف', 'Delete');
  String get save => _t('حفظ', 'Save');
  String get edit => _t('تعديل', 'Edit');
  String get done => _t('تم', 'Done');
  String get optional => _t('اختياري', 'Optional');

  // ---------------------------------------------------------------------------
  // Dashboard & Monthly Budget
  // ---------------------------------------------------------------------------

  String get dashboardTitle => _t('الرئيسية', 'Dashboard');
  String get totalBalance => _t('إجمالي الرصيد', 'Total balance');
  String get monthIncome => _t('دخل الشهر', 'Income this month');
  String get monthExpense => _t('مصروف الشهر', 'Expenses this month');
  String get spendingTrend => _t('الإنفاق الشهري', 'Monthly spending');
  String get recentTransactions => _t('أحدث المعاملات', 'Recent transactions');
  String get viewAll => _t('عرض الكل', 'View all');
  String get loadDemoData => _t('تحميل بيانات تجريبية', 'Load sample data');
  String get monthlyBudget => _t('الميزانية الشهرية', 'Monthly budget');
  String get setBudget => _t('تحديد الميزانية', 'Set budget');
  String get budgetWarning =>
      _t('قربت توصل لحد الميزانية الشهرية', 'Approaching monthly budget limit');
  String get budgetExceeded =>
      _t('تجاوزت الميزانية الشهرية', 'Monthly budget exceeded');
  String get dailyReminder => _t('التذكير اليومي', 'Daily reminder');

  // ---------------------------------------------------------------------------
  // Transactions & Search
  // ---------------------------------------------------------------------------

  String get transactionsTitle => _t('المعاملات', 'Transactions');
  String get searchHint => _t('ابحث في المعاملات...', 'Search transactions...');
  String get filters => _t('تصفية', 'Filters');
  String get all => _t('الكل', 'All');
  String get allCategories => _t('كل التصنيفات', 'All categories');
  String get expense => _t('مصروف', 'Expense');
  String get income => _t('دخل', 'Income');
  String get dateRange => _t('الفترة', 'Date range');
  String get clearFilters => _t('مسح التصفية', 'Clear filters');
  String get newTransaction => _t('معاملة جديدة', 'New transaction');
  String get editTransaction => _t('تعديل المعاملة', 'Edit transaction');
  String get saveTransaction => _t('حفظ المعاملة', 'Save transaction');
  String get amountLabel => _t('المبلغ', 'Amount');
  String get typeLabel => _t('النوع', 'Type');
  String get categoryLabel => _t('التصنيف', 'Category');
  String get dateLabel => _t('التاريخ', 'Date');
  String get descriptionLabel => _t('الوصف', 'Description');
  String get clearSearch => _t('مسح البحث', 'Clear search');
  String get selectCategory => _t('اختر التصنيف', 'Select category');
  String get clearCategory => _t('إزالة التصنيف', 'Remove category');
  String get clearDates => _t('إزالة الفترة', 'Remove dates');
  String results(int count) => _t('عدد المعاملات $count', 'Results · $count');
  String get noTransactions => _t('لا توجد معاملات بعد', 'No transactions yet');
  String get startTracking => _t(
        'سجّل أول دخل أو مصروف لتتابع معاملاتك هنا.',
        'Add your first income or expense to start tracking.',
      );
  String get noResults => _t('لا توجد نتائج مطابقة', 'No matching transactions');
  String get changeSearch => _t(
        'جرّب كلمة أخرى أو غيّر خيارات التصفية.',
        'Try another search or change the filters.',
      );
  String get changeFilters => _t(
        'غيّر النوع أو التصنيف أو الفترة لعرض معاملات أخرى.',
        'Try a different type, category or date range.',
      );
  String get checkDraft => _t(
        'راجع بيانات المعاملة وعدّلها قبل الحفظ.',
        'Review and edit this draft before saving.',
      );
  String get invalidAmount => _t(
        'أدخل مبلغًا موجبًا في النطاق المسموح بخانتين عشريتين على الأكثر.',
        'Enter a positive amount within range with up to two decimal places.',
      );
  String get totalLimit => _t(
        'الإجمالي يتجاوز الحد المسموح. راجع المبالغ.',
        'Total exceeds the supported limit. Check the amounts.',
      );
  String get chooseCategory => _t(
        'اختر تصنيفًا مناسبًا لنوع المعاملة.',
        'Choose a category for this transaction type.',
      );
  String get chooseDate => _t('اختر تاريخًا صالحًا.', 'Select a valid date.');
  String get saved => _t('تم حفظ المعاملة', 'Transaction saved');
  String get deleted => _t('تم حذف المعاملة', 'Transaction deleted');
  String get saveFailed => _t(
        'تعذّر الحفظ. بياناتك ما زالت هنا، حاول مرة أخرى.',
        'Could not save. Your changes are still here. Try again.',
      );
  String get deleteFailed => _t(
        'تعذّر حذف المعاملة. حاول مرة أخرى.',
        'Could not delete the transaction. Try again.',
      );
  String get refreshAfterWrite => _t(
        'تم تسجيل التغيير، لكن تعذّر تحديث القائمة. أعد تحميلها فقط.',
        'Change saved, but the list could not reload. Retry the refresh only.',
      );
  String get confirmDelete => _t('حذف المعاملة؟', 'Delete transaction?');
  String get irreversible => _t(
        'لا يمكن التراجع عن الحذف.',
        'This cannot be undone.',
      );
  String get discardTitle => _t(
        'تجاهل التعديلات غير المحفوظة؟',
        'Discard unsaved changes?',
      );
  String get discard => _t('تجاهل', 'Discard');

  // ---------------------------------------------------------------------------
  // AI Quick Add (Text, Voice, Receipt)
  // ---------------------------------------------------------------------------

  String get aiTitle => _t('الإضافة الذكية', 'AI Quick Add');
  String get aiSubtitle => _t(
        'اكتب أو اتكلم عن معاملاتك، أو صوّر فاتورة، وراجع النتيجة قبل الحفظ.',
        'Type or speak about transactions, or scan a receipt, then review before saving.',
      );
  String get voiceInput => _t('تسجيل صوتي', 'Voice input');
  String get scanReceipt => _t('تصوير فاتورة', 'Scan receipt');
  String get aiExtract => _t('استخرج المعاملات', 'Extract transactions');
  String get reviewTransactions => _t('راجع المعاملات قبل الحفظ', 'Review transactions');
  String get saveSelected => _t('حفظ المحدد', 'Save selected');
  String get transactionsSaved => _t('تم حفظ المعاملات.', 'Transactions saved.');

  // ---------------------------------------------------------------------------
  // Insights
  // ---------------------------------------------------------------------------

  String get insightsTitle => _t('تحليلات الشهر', 'Monthly insights');
  String get comparisonTitle =>
      _t('الشهر ده مقابل اللي فات', 'This month vs last month');
  String get topCategoryTitle => _t('أكبر بند مصروف', 'Largest category');
  String get categoryBreakdownTitle =>
      _t('توزيع المصروفات', 'Category breakdown');
  String get explainWithAi => _t('اشرح بالذكاء الاصطناعي', 'Explain with AI');

  // ---------------------------------------------------------------------------
  // Placeholder labels (Member 1 foundation)
  // ---------------------------------------------------------------------------

  String memberPlaceholderTitle(int memberNumber) => _t(
        'جاهز للتنفيذ — العضو $memberNumber',
        'Ready for Member $memberNumber',
      );

  // ---------------------------------------------------------------------------
  // Formatting
  // ---------------------------------------------------------------------------

  String get currency => _t('ج.م', 'EGP');

  String money(int cents, {bool withCurrency = true}) {
    final negative = cents < 0;
    final absolute = cents.abs();
    final whole = absolute ~/ 100;
    final fraction = (absolute % 100).toString().padLeft(2, '0');
    final value =
        '${negative ? '-' : ''}${_groupDigits(whole.toString())}.$fraction';
    return withCurrency ? '$value $currency' : value;
  }

  String compactMoney(int cents) {
    final value = cents / 100;
    final absolute = value.abs();
    final sign = value < 0 ? '-' : '';
    if (absolute >= 1000000) {
      return '$sign${(absolute / 1000000).toStringAsFixed(1)}M';
    }
    if (absolute >= 1000) {
      final digits = absolute >= 10000 ? 0 : 1;
      return '$sign${(absolute / 1000).toStringAsFixed(digits)}K';
    }
    return '$sign${absolute.round()}';
  }

  String percent(double value, {bool signed = false}) {
    final fixed = value.toStringAsFixed(1);
    final clean =
        fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
    final prefix = signed && value > 0 ? '+' : '';
    return '$prefix$clean%';
  }

  static const List<String> _arabicMonths = <String>[
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static const List<String> _englishMonths = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  String monthName(int month) {
    var index = month - 1;
    if (index < 0) index = 0;
    if (index > 11) index = 11;
    return isArabic ? _arabicMonths[index] : _englishMonths[index];
  }

  String shortMonthName(int month) {
    final name = monthName(month);
    return isArabic ? name : name.substring(0, 3);
  }

  String formatDate(DateTime date) =>
      '${date.day} ${monthName(date.month)} ${date.year}';

  String formatMonthYear(DateTime date) =>
      '${monthName(date.month)} ${date.year}';

  String category(SpendCategory category) {
    switch (category) {
      case SpendCategory.food:
        return _t('طعام', 'Food');
      case SpendCategory.transport:
        return _t('مواصلات', 'Transport');
      case SpendCategory.shopping:
        return _t('تسوق', 'Shopping');
      case SpendCategory.bills:
        return _t('فواتير', 'Bills');
      case SpendCategory.health:
        return _t('صحة', 'Health');
      case SpendCategory.education:
        return _t('تعليم', 'Education');
      case SpendCategory.entertainment:
        return _t('ترفيه', 'Entertainment');
      case SpendCategory.rent:
        return _t('إيجار', 'Rent');
      case SpendCategory.salary:
        return _t('راتب', 'Salary');
      case SpendCategory.freelance:
        return _t('عمل حر', 'Freelance');
      case SpendCategory.gift:
        return _t('هدية', 'Gift');
      case SpendCategory.other:
        return _t('أخرى', 'Other');
    }
  }

  String transactionType(TransactionType type) {
    switch (type) {
      case TransactionType.expense:
        return _t('مصروف', 'Expense');
      case TransactionType.income:
        return _t('دخل', 'Income');
    }
  }

  static String _groupDigits(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}

class AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const AppStringsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'ar' || locale.languageCode == 'en';

  @override
  Future<AppStrings> load(Locale locale) =>
      Future<AppStrings>.value(AppStrings(locale));

  @override
  bool shouldReload(AppStringsDelegate old) => false;
}
