/// SPoT: Κόμβοι του δέντρου καταλόγου 4 επιπέδων — 27-09-2026.
///
/// Projections (όχι οντότητες πίνακα): παράγονται in-memory από τον
/// `categoryTreeStreamProvider` πάνω στις ήδη-φορτωμένες λίστες (ΚΑΝΕΝΑ νέο
/// DB query, σκεπτικό §3). Ζουν στο `data/models` ως plain record typedefs —
/// χωρίς Freezed (pattern `ReceiptSummary`).
library;

import '../local/app_database.dart';

/// Κόμβος «Υποκατηγορία ▸ Τμήματα».
typedef SubCategoryTreeNode = ({
  /// Η υποκατηγορία του κόμβου.
  SubCategory subCategory,

  /// Τα τμήματα της υποκατηγορίας, αλφαβητικά (`[]` αν δεν έχει).
  List<ItemGroup> itemGroups,
});

/// Κόμβος δέντρου «Κατηγορία ▸ Υποκατηγορίες ▸ Τμήματα».
typedef CategoryTreeNode = ({
  /// Η κατηγορία του κόμβου.
  Category category,

  /// Οι υποκόμβοι της κατηγορίας, αλφαβητικά (`[]` αν δεν έχει).
  List<SubCategoryTreeNode> subNodes,
});

/// Συνθέτει το δέντρο in-memory πάνω σε ήδη-φορτωμένες λίστες (ΚΑΝΕΝΑ νέο
/// DB query, σκεπτικό §3) — pure function, testable χωρίς providers.
/// Μοναδική πηγή σύνθεσης (§1.1): τη χρησιμοποιεί ΚΑΙ ο
/// `categoryTreeStreamProvider` ΚΑΙ ο controller εξαγωγής καταλόγου
/// (ο controller δεν μπορεί να διαβάσει `.future` του composite provider —
/// εύρημα Φάσης 2 Βήματος 3: hang).
List<CategoryTreeNode> buildCategoryTreeNodes(
  List<Category> categories,
  List<SubCategory> subCategories,
  List<ItemGroup> itemGroups,
) => [
      for (final cat in categories)
        (
          category: cat,
          subNodes: [
            for (final sub in subCategories)
              if (sub.categoryId == cat.id)
                (
                  subCategory: sub,
                  itemGroups: [
                    for (final g in itemGroups)
                      if (g.subCategoryId == sub.id) g,
                  ],
                ),
          ],
        ),
    ];
