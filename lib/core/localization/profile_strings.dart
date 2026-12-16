/// Arabic strings for child profiles and the adult area.
abstract final class ProfileStrings {
  static const String whoPlays = 'مَن يلعب الآن؟';
  static const String adultsOnly = 'للكبار فقط';
  static const String gateQuestion = 'للمتابعة، اختر ناتج الجمع:';
  static const String cancel = 'إلغاء';
  static const String back = 'رجوع';
  static const String adultArea = 'ملفات الأطفال';
  static const String playAs = 'العب بهذا الملف';
  static const String playingNow = 'يلعب الآن';
  static const String addChild = 'إضافة طفل';
  static const String nicknameHint = 'اسم مختصر (اختياري)';
  static const String add = 'إضافة';
  static const String stars = 'نجوم المسار';
  static const String reset = 'إعادة ضبط التقدّم';
  static const String delete = 'حذف الملف';

  /// «طفل ١» for child-facing screens; [western] gives «طفل 1» for the
  /// adult area, which shows Western digits (1, 2, 3).
  static String childN(int n, {bool western = false}) =>
      'طفل ${western ? westernDigits(n) : toArabicDigits(n)}';

  // Reset learning progress.
  static String resetTitle(String name) => 'إعادة ضبط تقدّم «$name»؟';
  static const String resetBody = 'سيُمسح: الخطوات المكتملة، ونجوم المسار، ونقاط الحفظ داخل الألعاب.\n'
      'وبحسب الخيار الافتراضي تُحذف أيضًا كل سجلات التعلّم: الجلسات، والمحاولات، وأدلة القراءة التي سجّلها المراقب.';
  static const String resetDeleteAll = 'إعادة الضبط وحذف كل السجلات';
  static const String resetKeepEvidence = 'إعادة الضبط مع الاحتفاظ بسجلات التعلّم…';
  static const String keepTitle = 'تأكيد الاحتفاظ بسجلات التعلّم';
  static const String keepBody = 'سيُحتفَظ لهذا الطفل فقط بـ: الجلسات، والمحاولات، وأدلة القراءة التي سجّلها المراقب.\n\n'
      'السبب: ليتمكّن فريق القياس من مقارنة تعلّم الطفل قبل إعادة الضبط وبعدها.\n\n'
      'تُعلَّم هذه السجلات بأنها من قبل إعادة الضبط، ولا تُحتسب تقدّمًا جديدًا، ولا تظهر لأي طفل آخر. '
      'وتُحذف نهائيًا إذا حُذف ملف الطفل.';
  static const String keepConfirm = 'أؤكّد الاحتفاظ وإعادة الضبط';

  // Delete child profile.
  static String deleteTitle(String name) => 'حذف ملف «$name» وكل بياناته؟';
  static const String deleteBody = 'سيُحذف نهائيًا: الملف، والخطوات المكتملة، ونجوم المسار، ونقاط الحفظ، والجلسات، '
      'والمحاولات، وأدلة القراءة. لا يمكن التراجع عن ذلك.';
  static const String deleteConfirm = 'حذف نهائيًا';

  static const String notSaving = 'تنبيه: تعذّر فتح ملف الحفظ، ولن يُحفظ التقدّم في هذه الجلسة.';

  /// Western digits (1, 2, 3…) for the adult area (gear long-press). Display
  /// only: values are never parsed back from these strings.
  static String westernDigits(int n) => n.toString();

  static String toArabicDigits(int n) {
    const String d = '٠١٢٣٤٥٦٧٨٩';
    return n.toString().split('').map((String c) => d[int.parse(c)]).join();
  }
}
