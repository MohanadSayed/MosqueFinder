// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'باحث المساجد';

  @override
  String get nearbyMosques => 'المساجد القريبة';

  @override
  String get prayerTimes => 'أوقات الصلاة';

  @override
  String get qiblaDirection => 'اتجاه القبلة';

  @override
  String get favorites => 'المفضلة';

  @override
  String get settings => 'الإعدادات';

  @override
  String distanceKm(String distance) {
    return 'على بعد $distance كم';
  }

  @override
  String get directions => 'الاتجاهات';

  @override
  String get callUs => 'اتصال';

  @override
  String get share => 'مشاركة';

  @override
  String get searchMosques => 'البحث عن مساجد...';

  @override
  String get noMosquesFound => 'لم يتم العثور على مساجد';

  @override
  String get fajr => 'الفجر';

  @override
  String get dhuhr => 'الظهر';

  @override
  String get asr => 'العصر';

  @override
  String get maghrib => 'المغرب';

  @override
  String get isha => 'العشاء';

  @override
  String get nextPrayer => 'الصلاة القادمة';

  @override
  String get loading => 'جاري التحميل...';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get error => 'خطأ';

  @override
  String get noSavedMosques => 'لا توجد مساجد محفوظة بعد';

  @override
  String get saveFavorites => 'احفظ مساجدك المفضلة للعثور عليها بسهولة لاحقاً.';

  @override
  String get searchAnywhere => 'ابحث عن مساجد في مصر...';

  @override
  String get large => 'كبير';

  @override
  String get small => 'صغير';

  @override
  String get medium => 'متوسط';

  @override
  String get nearby => 'قريب';

  @override
  String get all => 'الكل';

  @override
  String get details => 'التفاصيل';

  @override
  String get osmMap => 'خريطة OSM';

  @override
  String get guestUser => 'ضيف';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get signInToSync => 'سجل الدخول لمزامنة مفضلاتك';

  @override
  String get editProfile => 'تعديل الملف الشخصي';

  @override
  String get updatePersonalInfo => 'تحديث معلوماتك الشخصية';

  @override
  String get privacySettings => 'إعدادات الخصوصية';

  @override
  String get manageDataPermissions => 'إدارة بياناتك وأذوناتك';

  @override
  String get locationServices => 'خدمات الموقع';

  @override
  String get allowLocationAccess => 'السماح بالوصول إلى موقعك للمساجد القريبة';

  @override
  String get prayerReminders => 'تذكيرات أوقات الصلاة';

  @override
  String get notifyBeforePrayer => 'تنبيه قبل كل صلاة';

  @override
  String get aboutApp => 'عن باحث المساجد';

  @override
  String version(Object version) {
    return 'الإصدار $version';
  }

  @override
  String get privacyPolicy => 'سياسة الخصوصية';

  @override
  String get howWeHandleData => 'كيف نتعامل مع بياناتك';

  @override
  String get dataSources => 'مصادر البيانات';

  @override
  String get osmAndAladhan => 'OpenStreetMap و AlAdhan API';

  @override
  String get calculationMethod => 'طريقة الحساب';

  @override
  String get defaultLocation => 'الموقع الافتراضي';

  @override
  String get mapProvider => 'مزود الخريطة';

  @override
  String get autoRefreshInterval => 'فترة التحديث التلقائي';

  @override
  String get darkMode => 'الوضع الداكن';

  @override
  String get useDarkTheme => 'استخدم المظهر الداكن في التطبيق';

  @override
  String get language => 'اللغة';

  @override
  String get noResults => 'لم يتم العثور على نتائج';

  @override
  String get adjustSearchFilters => 'حاول تعديل بحثك أو فلاترك.';

  @override
  String get filterTitle => 'تصفية المساجد';

  @override
  String get filterProximity => 'المسافة';

  @override
  String get filterNearby => 'قريب';

  @override
  String get filterSize => 'الحجم';

  @override
  String get filterAll => 'الكل';

  @override
  String get clear => 'مسح';

  @override
  String get apply => 'تطبيق';
}
