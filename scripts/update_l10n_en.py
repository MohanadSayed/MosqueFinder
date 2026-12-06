with open(r"D:\MyProjects_M.S\MosqueFinder_App\lib\l10n\app_localizations_en.dart", "r", encoding="utf-8") as f:
    content = f.read()
old = "String get adjustSearchFilters => 'Try adjusting your search or filters.';"
new = """String get adjustSearchFilters => 'Try adjusting your search or filters.';

  @override
  String get filterTitle => 'Filter Mosques';

  @override
  String get filterProximity => 'Proximity';

  @override
  String get filterNearby => 'Nearby';

  @override
  String get filterSize => 'Size';

  @override
  String get filterAll => 'All';

  @override
  String get clear => 'Clear';

  @override
  String get apply => 'Apply';"""
content = content.replace(old, new)
with open(r"D:\MyProjects_M.S\MosqueFinder_App\lib\l10n\app_localizations_en.dart", "w", encoding="utf-8") as f:
    f.write(content)
print("EN updated")
