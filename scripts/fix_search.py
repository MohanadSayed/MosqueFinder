with open(r"D:\MyProjects_M.S\MosqueFinder_App\lib\ui\screens\search\search_screen.dart", "r", encoding="utf-8") as f:
    lines = f.readlines()

for i, line in enumerate(lines):
    # Fix lines 98-101 (0-indexed: 97-100) - change _filterChip to _filterChipSize for size filters
    if i >= 97 and i <= 100 and "_filterChip(ctx," in line and "MosqueSize" in line:
        lines[i] = line.replace("_filterChip(ctx,", "_filterChipSize(ctx,")

with open(r"D:\MyProjects_M.S\MosqueFinder_App\lib\ui\screens\search\search_screen.dart", "w", encoding="utf-8") as f:
    f.writelines(lines)
print("Fixed search_screen.dart - changed _filterChip to _filterChipSize for size filters")
