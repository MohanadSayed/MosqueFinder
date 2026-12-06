with open(r"D:\MyProjects_M.S\MosqueFinder_App\lib\l10n\app_localizations_ar.dart", "r", encoding="utf-8") as f:
    content = f.read()
old = "String get adjustSearchFilters => 'حاول تعديل بحثك أو فلاترك.';"
new = """String get adjustSearchFilters => 'حاول تعديل بحثك أو فلاترك.';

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
  String get apply => 'تطبيق';"""
content = content.replace(old, new)
with open(r"D:\MyProjects_M.S\MosqueFinder_App\lib\l10n\app_localizations_ar.dart", "w", encoding="utf-8") as f:
    f.write(content)
print("AR updated")
