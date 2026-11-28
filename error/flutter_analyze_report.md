# Flutter Analyze Report

Generated on: 2026-11-28 09:59:54

Command used:

```bash
flutter analyze --no-fatal-infos --no-fatal-warnings
```

## Resolution (updated 2026-11-28)

All 170 issues in this report have been fixed. `flutter analyze` now reports **No issues found!** (exit code 0).

What was changed:

1. **Wrong package name (124 errors/warnings + 24 infos).** Replaced all `package:reader/...` imports with `package:pdf_reader/...` across 8 files (24 imports). Every referenced class/file already existed in `lib/`; the incorrect package prefix caused the `uri_does_not_exist`, `depend_on_referenced_packages`, and all cascading `undefined_*` / override / nullability errors.
2. **Deprecated Material library (22 infos).** Applied the SDK's official migration via `dart fix --apply`, which replaced all `package:flutter/material.dart` imports with `package:material_ui/material_ui.dart` and added `material_ui` to `pubspec.yaml` (pinned to `^1.11.1`).
3. Ran `flutter pub get` to resolve the new dependency.

Verification:

- `flutter analyze` → No issues found!
- `flutter build web --release` → built successfully

The original issue list below is kept for reference.

## Summary

| Severity | Count |
| --- | ---: |
| Errors | 119 |
| Warnings | 5 |
| Info | 46 |
| **Total** | **170** |

## Likely root causes (read this first)

1. **Wrong package name in imports.** Almost all broken files import `package:reader/...`.
   The current package is `pdf_reader`, so these should be relative imports (e.g. ../../core/utils/app_logger.dart)
   or `package:pdf_reader/...`. Every `uri_does_not_exist` / `depend_on_referenced_packages` issue stems from this.
2. **Missing files / classes.** These referenced declarations do not exist anywhere in `lib/`:
   `AppLogger`, `Book`, `ReadingProgress`, `IBookRepository`, `IReadingProgressRepository`,
   `ITextExtractionService`, `IPdfOcrService`, `OcrPageResult`, `ExtractedTextPassage`, `OcrScript`, `OcrStatus`.
3. **Cascading errors.** Because the imports fail, all `undefined_class`, `undefined_identifier`,
   `non_type_as_type_argument`, `undefined_method`, `type_test_with_undefined_name`, `cast_to_non_type`,
   `implements_non_class`, `override_on_non_overriding_member`, `return_of_invalid_type_from_closure`,
   `dead_code`, and nullable-access errors are downstream effects. Fix imports + missing models first.
4. **Deprecated API.** Many files import `package:flutter/material.dart`, deprecated after v3.47.0-0.0.pre.
   Replace with `package:material_ui/material_ui.dart` where appropriate.

## Issues grouped by file


### lib/app/app.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/app/di/injection.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| error | `return_of_invalid_type_from_closure` | line 108, col 13 | The returned type 'TextExtractionServiceImpl' isn't returnable from a 'ITextExtractionService' function, as required by the closure's context |

### lib/app/router/app_router.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/app/router/scaffold_with_nav_bar.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/app/theme/app_theme.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/app/theme/app_theme_cubit.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/core/constants/app_colors.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/core/theme/neumorphic_decorations.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/core/widgets/neumorphic_button.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/core/widgets/neumorphic_slider.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/core/widgets/tap_to_toggle.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/features/bookmarks/presentation/bookmarks_screen.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/features/highlights/presentation/highlights_screen.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/features/library/presentation/library_screen.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/features/pdf_reader/presentation/cubit/pdf_reader_cubit.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| error | `uri_does_not_exist` | line 6, col 8 | Target of URI doesn't exist: 'package:reader/core/utils/app_logger.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `uri_does_not_exist` | line 7, col 8 | Target of URI doesn't exist: 'package:reader/features/library/domain/models/reading_progress.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `uri_does_not_exist` | line 8, col 8 | Target of URI doesn't exist: 'package:reader/features/library/domain/repositories/book_repository.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `uri_does_not_exist` | line 9, col 8 | Target of URI doesn't exist: 'package:reader/features/library/domain/repositories/reading_progress_repository.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `undefined_class` | line 14, col 9 | Undefined class 'IBookRepository'. Try changing the name to the name of an existing class, or creating a class with the name 'IBookRepository' |
| error | `undefined_class` | line 15, col 9 | Undefined class 'IReadingProgressRepository'. Try changing the name to the name of an existing class, or creating a class with the name 'IReadingProgressRepository' |
| error | `undefined_identifier` | line 91, col 7 | Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 97, col 9 | Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_method` | line 109, col 20 | The method 'ReadingProgress' isn't defined for the type 'PdfReaderCubit'. Try correcting the name to the name of an existing method, or defining a method named 'ReadingProgress' |
| error | `undefined_identifier` | line 122, col 7 | Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 138, col 7 | Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 201, col 9 | Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name |
| info | `deprecated_member_use` | line 4, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |
| info | `depend_on_referenced_packages` | line 6, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |
| info | `depend_on_referenced_packages` | line 7, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |
| info | `depend_on_referenced_packages` | line 8, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |
| info | `depend_on_referenced_packages` | line 9, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |

### lib/features/pdf_reader/presentation/cubit/pdf_reader_state.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| error | `uri_does_not_exist` | line 3, col 8 | Target of URI doesn't exist: 'package:reader/features/library/domain/models/book.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `uri_does_not_exist` | line 4, col 8 | Target of URI doesn't exist: 'package:reader/features/library/domain/models/reading_progress.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `undefined_class` | line 20, col 9 | Undefined class 'Book'. Try changing the name to the name of an existing class, or creating a class with the name 'Book' |
| error | `undefined_class` | line 21, col 9 | Undefined class 'ReadingProgress'. Try changing the name to the name of an existing class, or creating a class with the name 'ReadingProgress' |
| error | `undefined_class` | line 47, col 5 | Undefined class 'Book'. Try changing the name to the name of an existing class, or creating a class with the name 'Book' |
| error | `undefined_class` | line 48, col 5 | Undefined class 'ReadingProgress'. Try changing the name to the name of an existing class, or creating a class with the name 'ReadingProgress' |
| info | `deprecated_member_use` | line 2, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |
| info | `depend_on_referenced_packages` | line 3, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |
| info | `depend_on_referenced_packages` | line 4, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |

### lib/features/pdf_reader/presentation/screens/pdf_reader_screen.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| error | `uri_does_not_exist` | line 12, col 8 | Target of URI doesn't exist: 'package:reader/features/text_selection/presentation/cubit/text_selection_cubit.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `uri_does_not_exist` | line 13, col 8 | Target of URI doesn't exist: 'package:reader/features/text_selection/presentation/widgets/text_selection_sheet.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `undefined_class` | line 31, col 14 | Undefined class 'TextSelectionCubit'. Try changing the name to the name of an existing class, or creating a class with the name 'TextSelectionCubit' |
| error | `non_type_as_type_argument` | line 41, col 29 | The name 'TextSelectionCubit' isn't a type, so it can't be used as a type argument. Try correcting the name to an existing type, or defining a type named 'TextSelectionCubit' |
| error | `undefined_identifier` | line 66, col 13 | Undefined name 'TextSelectionSheet'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 76, col 11 | Undefined name 'TextSelectionSheet'. Try correcting the name to one that is defined, or defining the name |
| info | `deprecated_member_use` | line 3, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |
| info | `depend_on_referenced_packages` | line 12, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |
| info | `depend_on_referenced_packages` | line 13, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |

### lib/features/pdf_reader/presentation/widgets/pdf_controls_overlay.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/features/pdf_reader/presentation/widgets/pdf_page_slider.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/features/pdf_reader/presentation/widgets/reading_tone_matrices.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/features/settings/presentation/settings_screen.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

### lib/features/text_selection/data/services/text_extraction_service_impl.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| error | `uri_does_not_exist` | line 5, col 8 | Target of URI doesn't exist: 'package:reader/core/utils/app_logger.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `uri_does_not_exist` | line 6, col 8 | Target of URI doesn't exist: 'package:reader/features/ocr/domain/models/ocr_page_result.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `uri_does_not_exist` | line 7, col 8 | Target of URI doesn't exist: 'package:reader/features/ocr/domain/services/pdf_ocr_service.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `uri_does_not_exist` | line 8, col 8 | Target of URI doesn't exist: 'package:reader/features/text_selection/domain/models/extracted_text_passage.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `uri_does_not_exist` | line 9, col 8 | Target of URI doesn't exist: 'package:reader/features/text_selection/domain/services/text_extraction_service.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `implements_non_class` | line 11, col 44 | Classes and mixins can only implement other classes and mixins. Try specifying a class or mixin, or remove the name from the list |
| error | `undefined_class` | line 12, col 9 | Undefined class 'IPdfOcrService'. Try changing the name to the name of an existing class, or creating a class with the name 'IPdfOcrService' |
| error | `non_type_as_type_argument` | line 17, col 10 | The name 'ExtractedTextPassage' isn't a type, so it can't be used as a type argument. Try correcting the name to an existing type, or defining a type named 'ExtractedTextPassage' |
| error | `undefined_identifier` | line 27, col 7 | Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 48, col 7 | Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_method` | line 62, col 12 | The method 'ExtractedTextPassage' isn't defined for the type 'TextExtractionServiceImpl'. Try correcting the name to the name of an existing method, or defining a method named 'ExtractedTextPassage' |
| error | `non_type_as_type_argument` | line 73, col 10 | The name 'ExtractedTextPassage' isn't a type, so it can't be used as a type argument. Try correcting the name to an existing type, or defining a type named 'ExtractedTextPassage' |
| error | `undefined_class` | line 77, col 5 | Undefined class 'OcrScript'. Try changing the name to the name of an existing class, or creating a class with the name 'OcrScript' |
| error | `undefined_identifier` | line 77, col 24 | Undefined name 'OcrScript'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 79, col 5 | Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 89, col 29 | Undefined name 'OcrStatus'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_method` | line 90, col 14 | The method 'ExtractedTextPassage' isn't defined for the type 'TextExtractionServiceImpl'. Try correcting the name to the name of an existing method, or defining a method named 'ExtractedTextPassage' |
| error | `undefined_identifier` | line 104, col 29 | Undefined name 'OcrStatus'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_method` | line 106, col 12 | The method 'ExtractedTextPassage' isn't defined for the type 'TextExtractionServiceImpl'. Try correcting the name to the name of an existing method, or defining a method named 'ExtractedTextPassage' |
| warning | `override_on_non_overriding_member` | line 17, col 32 | The method doesn't override an inherited method. Try updating this class to match the superclass, or removing the override annotation |
| warning | `override_on_non_overriding_member` | line 73, col 32 | The method doesn't override an inherited method. Try updating this class to match the superclass, or removing the override annotation |
| warning | `override_on_non_overriding_member` | line 119, col 11 | The method doesn't override an inherited method. Try updating this class to match the superclass, or removing the override annotation |
| info | `depend_on_referenced_packages` | line 5, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |
| info | `depend_on_referenced_packages` | line 6, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |
| info | `depend_on_referenced_packages` | line 7, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |
| info | `depend_on_referenced_packages` | line 8, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |
| info | `depend_on_referenced_packages` | line 9, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |

### lib/features/text_selection/domain/services/text_extraction_service.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| error | `uri_does_not_exist` | line 1, col 8 | Target of URI doesn't exist: 'package:reader/features/ocr/domain/models/ocr_page_result.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `uri_does_not_exist` | line 2, col 8 | Target of URI doesn't exist: 'package:reader/features/text_selection/domain/models/extracted_text_passage.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `non_type_as_type_argument` | line 5, col 10 | The name 'ExtractedTextPassage' isn't a type, so it can't be used as a type argument. Try correcting the name to an existing type, or defining a type named 'ExtractedTextPassage' |
| error | `non_type_as_type_argument` | line 12, col 10 | The name 'ExtractedTextPassage' isn't a type, so it can't be used as a type argument. Try correcting the name to an existing type, or defining a type named 'ExtractedTextPassage' |
| error | `undefined_class` | line 16, col 5 | Undefined class 'OcrScript'. Try changing the name to the name of an existing class, or creating a class with the name 'OcrScript' |
| error | `undefined_identifier` | line 16, col 24 | Undefined name 'OcrScript'. Try correcting the name to one that is defined, or defining the name |
| info | `depend_on_referenced_packages` | line 1, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |
| info | `depend_on_referenced_packages` | line 2, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |

### lib/features/text_selection/presentation/cubit/text_selection_cubit.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| error | `uri_does_not_exist` | line 2, col 8 | Target of URI doesn't exist: 'package:reader/core/utils/app_logger.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `uri_does_not_exist` | line 3, col 8 | Target of URI doesn't exist: 'package:reader/features/ocr/domain/models/ocr_page_result.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `uri_does_not_exist` | line 4, col 8 | Target of URI doesn't exist: 'package:reader/features/text_selection/domain/services/text_extraction_service.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `undefined_class` | line 9, col 9 | Undefined class 'ITextExtractionService'. Try changing the name to the name of an existing class, or creating a class with the name 'ITextExtractionService' |
| error | `undefined_identifier` | line 32, col 7 | Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_class` | line 45, col 5 | Undefined class 'OcrScript'. Try changing the name to the name of an existing class, or creating a class with the name 'OcrScript' |
| error | `undefined_identifier` | line 45, col 24 | Undefined name 'OcrScript'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 63, col 7 | Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name |
| info | `depend_on_referenced_packages` | line 2, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |
| info | `depend_on_referenced_packages` | line 3, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |
| info | `depend_on_referenced_packages` | line 4, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |

### lib/features/text_selection/presentation/cubit/text_selection_state.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| error | `uri_does_not_exist` | line 2, col 8 | Target of URI doesn't exist: 'package:reader/features/text_selection/domain/models/extracted_text_passage.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `undefined_class` | line 23, col 9 | Undefined class 'ExtractedTextPassage'. Try changing the name to the name of an existing class, or creating a class with the name 'ExtractedTextPassage' |
| error | `undefined_class` | line 32, col 5 | Undefined class 'ExtractedTextPassage'. Try changing the name to the name of an existing class, or creating a class with the name 'ExtractedTextPassage' |
| info | `depend_on_referenced_packages` | line 2, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |

### lib/features/text_selection/presentation/widgets/text_selection_sheet.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| error | `uri_does_not_exist` | line 4, col 8 | Target of URI doesn't exist: 'package:reader/core/constants/app_colors.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `uri_does_not_exist` | line 5, col 8 | Target of URI doesn't exist: 'package:reader/core/theme/neumorphic_decorations.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `uri_does_not_exist` | line 6, col 8 | Target of URI doesn't exist: 'package:reader/core/widgets/neumorphic_button.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `uri_does_not_exist` | line 7, col 8 | Target of URI doesn't exist: 'package:reader/features/text_selection/presentation/cubit/text_selection_cubit.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `uri_does_not_exist` | line 8, col 8 | Target of URI doesn't exist: 'package:reader/features/text_selection/presentation/cubit/text_selection_state.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist |
| error | `undefined_class` | line 11, col 9 | Undefined class 'TextSelectionCubit'. Try changing the name to the name of an existing class, or creating a class with the name 'TextSelectionCubit' |
| error | `undefined_class` | line 22, col 14 | Undefined class 'TextSelectionCubit'. Try changing the name to the name of an existing class, or creating a class with the name 'TextSelectionCubit' |
| error | `undefined_identifier` | line 29, col 33 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 29, col 55 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `type_test_with_undefined_name` | line 51, col 47 | The name 'TextSelectionSuccess' isn't defined, so it can't be used in an 'is' expression. Try changing the name to the name of an existing type, or creating a type with the name 'TextSelectionSuccess' |
| error | `cast_to_non_type` | line 52, col 34 | The name 'TextSelectionSuccess' isn't a type, so it can't be used in an 'as' expression. Try changing the name to the name of an existing type, or creating a type with the name 'TextSelectionSuccess' |
| error | `non_type_as_type_argument` | line 68, col 24 | The name 'TextSelectionCubit' isn't a type, so it can't be used as a type argument. Try correcting the name to an existing type, or defining a type named 'TextSelectionCubit' |
| error | `non_type_as_type_argument` | line 68, col 44 | The name 'TextSelectionState' isn't a type, so it can't be used as a type argument. Try correcting the name to an existing type, or defining a type named 'TextSelectionState' |
| error | `undefined_identifier` | line 83, col 37 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 83, col 59 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `type_test_with_undefined_name` | line 90, col 28 | The name 'TextSelectionLoading' isn't defined, so it can't be used in an 'is' expression. Try changing the name to the name of an existing type, or creating a type with the name 'TextSelectionLoading' |
| error | `undefined_identifier` | line 97, col 31 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 98, col 31 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `unchecked_use_of_nullable_value` | line 102, col 31 | The property 'message' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') |
| error | `undefined_identifier` | line 107, col 33 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 108, col 33 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `type_test_with_undefined_name` | line 115, col 35 | The name 'TextSelectionError' isn't defined, so it can't be used in an 'is' expression. Try changing the name to the name of an existing type, or creating a type with the name 'TextSelectionError' |
| error | `unchecked_use_of_nullable_value` | line 126, col 31 | The property 'message' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') |
| error | `undefined_identifier` | line 131, col 33 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 132, col 33 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_method` | line 136, col 23 | The method 'NeumorphicButton' isn't defined for the type '_TextSelectionSheetState'. Try correcting the name to the name of an existing method, or defining a method named 'NeumorphicButton' |
| error | `type_test_with_undefined_name` | line 143, col 35 | The name 'TextSelectionSuccess' isn't defined, so it can't be used in an 'is' expression. Try changing the name to the name of an existing type, or creating a type with the name 'TextSelectionSuccess' |
| error | `unchecked_use_of_nullable_value` | line 151, col 33 | The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') |
| error | `undefined_identifier` | line 156, col 33 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 157, col 33 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `unchecked_use_of_nullable_value` | line 161, col 33 | The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') |
| error | `undefined_identifier` | line 168, col 35 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 169, col 35 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `unchecked_use_of_nullable_value` | line 181, col 36 | The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') |
| error | `undefined_identifier` | line 184, col 45 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 185, col 45 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `unchecked_use_of_nullable_value` | line 190, col 31 | The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') |
| error | `unchecked_use_of_nullable_value` | line 194, col 40 | The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') |
| error | `undefined_identifier` | line 197, col 39 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 198, col 39 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 213, col 31 | Undefined name 'NeumorphicDecorations'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 215, col 28 | Undefined name 'NeumorphicShape'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 225, col 39 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 225, col 59 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `unchecked_use_of_nullable_value` | line 237, col 27 | The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') |
| error | `unchecked_use_of_nullable_value` | line 238, col 27 | The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') |
| error | `unchecked_use_of_nullable_value` | line 239, col 31 | The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') |
| error | `undefined_identifier` | line 250, col 33 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 251, col 33 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 260, col 35 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 261, col 35 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 273, col 31 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 274, col 31 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `unchecked_use_of_nullable_value` | line 278, col 31 | The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') |
| error | `undefined_identifier` | line 283, col 33 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 284, col 33 | Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_identifier` | line 298, col 21 | Undefined name 'NeumorphicButton'. Try correcting the name to one that is defined, or defining the name |
| error | `undefined_method` | line 319, col 30 | The method 'NeumorphicButton' isn't defined for the type '_TextSelectionSheetState'. Try correcting the name to the name of an existing method, or defining a method named 'NeumorphicButton' |
| warning | `dead_code` | line 53, col 11 | Dead code. Try removing the code, or fixing the code before it so that it can be reached |
| warning | `dead_code` | line 115, col 26 | Dead code. Try removing the code, or fixing the code before it so that it can be reached |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |
| info | `depend_on_referenced_packages` | line 4, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |
| info | `depend_on_referenced_packages` | line 5, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |
| info | `depend_on_referenced_packages` | line 6, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |
| info | `depend_on_referenced_packages` | line 7, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |
| info | `depend_on_referenced_packages` | line 8, col 8 | The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file |

### lib/main.dart

| Severity | Code | Location | Message |
| --- | --- | --- | --- |
| info | `deprecated_member_use` | line 1, col 1 | 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement |

## Raw analyzer output

```text
Analyzing pdf_reader...

   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\app\app.dart:1:1 - deprecated_member_use
  error - The returned type 'TextExtractionServiceImpl' isn't returnable from a 'ITextExtractionService' function, as required by the closure's context - lib\app\di\injection.dart:108:13 - return_of_invalid_type_from_closure
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\app\router\app_router.dart:1:1 - deprecated_member_use
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\app\router\scaffold_with_nav_bar.dart:1:1 - deprecated_member_use
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\app\theme\app_theme.dart:1:1 - deprecated_member_use
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\app\theme\app_theme_cubit.dart:1:1 - deprecated_member_use
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\core\constants\app_colors.dart:1:1 - deprecated_member_use
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\core\theme\neumorphic_decorations.dart:1:1 - deprecated_member_use
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\core\widgets\neumorphic_button.dart:1:1 - deprecated_member_use
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\core\widgets\neumorphic_slider.dart:1:1 - deprecated_member_use
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\core\widgets\tap_to_toggle.dart:1:1 - deprecated_member_use
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\features\bookmarks\presentation\bookmarks_screen.dart:1:1 - deprecated_member_use
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\features\highlights\presentation\highlights_screen.dart:1:1 - deprecated_member_use
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\features\library\presentation\library_screen.dart:1:1 - deprecated_member_use
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:4:1 - deprecated_member_use
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:6:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/core/utils/app_logger.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:6:8 - uri_does_not_exist
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:7:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/library/domain/models/reading_progress.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:7:8 - uri_does_not_exist
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:8:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/library/domain/repositories/book_repository.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:8:8 - uri_does_not_exist
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:9:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/library/domain/repositories/reading_progress_repository.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:9:8 - uri_does_not_exist
  error - Undefined class 'IBookRepository'. Try changing the name to the name of an existing class, or creating a class with the name 'IBookRepository' - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:14:9 - undefined_class
  error - Undefined class 'IReadingProgressRepository'. Try changing the name to the name of an existing class, or creating a class with the name 'IReadingProgressRepository' - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:15:9 - undefined_class
  error - Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:91:7 - undefined_identifier
  error - Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:97:9 - undefined_identifier
  error - The method 'ReadingProgress' isn't defined for the type 'PdfReaderCubit'. Try correcting the name to the name of an existing method, or defining a method named 'ReadingProgress' - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:109:20 - undefined_method
  error - Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:122:7 - undefined_identifier
  error - Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:138:7 - undefined_identifier
  error - Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name - lib\features\pdf_reader\presentation\cubit\pdf_reader_cubit.dart:201:9 - undefined_identifier
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\features\pdf_reader\presentation\cubit\pdf_reader_state.dart:2:1 - deprecated_member_use
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\pdf_reader\presentation\cubit\pdf_reader_state.dart:3:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/library/domain/models/book.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\pdf_reader\presentation\cubit\pdf_reader_state.dart:3:8 - uri_does_not_exist
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\pdf_reader\presentation\cubit\pdf_reader_state.dart:4:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/library/domain/models/reading_progress.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\pdf_reader\presentation\cubit\pdf_reader_state.dart:4:8 - uri_does_not_exist
  error - Undefined class 'Book'. Try changing the name to the name of an existing class, or creating a class with the name 'Book' - lib\features\pdf_reader\presentation\cubit\pdf_reader_state.dart:20:9 - undefined_class
  error - Undefined class 'ReadingProgress'. Try changing the name to the name of an existing class, or creating a class with the name 'ReadingProgress' - lib\features\pdf_reader\presentation\cubit\pdf_reader_state.dart:21:9 - undefined_class
  error - Undefined class 'Book'. Try changing the name to the name of an existing class, or creating a class with the name 'Book' - lib\features\pdf_reader\presentation\cubit\pdf_reader_state.dart:47:5 - undefined_class
  error - Undefined class 'ReadingProgress'. Try changing the name to the name of an existing class, or creating a class with the name 'ReadingProgress' - lib\features\pdf_reader\presentation\cubit\pdf_reader_state.dart:48:5 - undefined_class
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\features\pdf_reader\presentation\screens\pdf_reader_screen.dart:3:1 - deprecated_member_use
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\pdf_reader\presentation\screens\pdf_reader_screen.dart:12:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/text_selection/presentation/cubit/text_selection_cubit.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\pdf_reader\presentation\screens\pdf_reader_screen.dart:12:8 - uri_does_not_exist
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\pdf_reader\presentation\screens\pdf_reader_screen.dart:13:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/text_selection/presentation/widgets/text_selection_sheet.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\pdf_reader\presentation\screens\pdf_reader_screen.dart:13:8 - uri_does_not_exist
  error - Undefined class 'TextSelectionCubit'. Try changing the name to the name of an existing class, or creating a class with the name 'TextSelectionCubit' - lib\features\pdf_reader\presentation\screens\pdf_reader_screen.dart:31:14 - undefined_class
  error - The name 'TextSelectionCubit' isn't a type, so it can't be used as a type argument. Try correcting the name to an existing type, or defining a type named 'TextSelectionCubit' - lib\features\pdf_reader\presentation\screens\pdf_reader_screen.dart:41:29 - non_type_as_type_argument
  error - Undefined name 'TextSelectionSheet'. Try correcting the name to one that is defined, or defining the name - lib\features\pdf_reader\presentation\screens\pdf_reader_screen.dart:66:13 - undefined_identifier
  error - Undefined name 'TextSelectionSheet'. Try correcting the name to one that is defined, or defining the name - lib\features\pdf_reader\presentation\screens\pdf_reader_screen.dart:76:11 - undefined_identifier
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\features\pdf_reader\presentation\widgets\pdf_controls_overlay.dart:1:1 - deprecated_member_use
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\features\pdf_reader\presentation\widgets\pdf_page_slider.dart:1:1 - deprecated_member_use
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\features\pdf_reader\presentation\widgets\reading_tone_matrices.dart:1:1 - deprecated_member_use
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\features\settings\presentation\settings_screen.dart:1:1 - deprecated_member_use
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\text_selection\data\services\text_extraction_service_impl.dart:5:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/core/utils/app_logger.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\text_selection\data\services\text_extraction_service_impl.dart:5:8 - uri_does_not_exist
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\text_selection\data\services\text_extraction_service_impl.dart:6:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/ocr/domain/models/ocr_page_result.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\text_selection\data\services\text_extraction_service_impl.dart:6:8 - uri_does_not_exist
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\text_selection\data\services\text_extraction_service_impl.dart:7:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/ocr/domain/services/pdf_ocr_service.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\text_selection\data\services\text_extraction_service_impl.dart:7:8 - uri_does_not_exist
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\text_selection\data\services\text_extraction_service_impl.dart:8:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/text_selection/domain/models/extracted_text_passage.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\text_selection\data\services\text_extraction_service_impl.dart:8:8 - uri_does_not_exist
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\text_selection\data\services\text_extraction_service_impl.dart:9:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/text_selection/domain/services/text_extraction_service.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\text_selection\data\services\text_extraction_service_impl.dart:9:8 - uri_does_not_exist
  error - Classes and mixins can only implement other classes and mixins. Try specifying a class or mixin, or remove the name from the list - lib\features\text_selection\data\services\text_extraction_service_impl.dart:11:44 - implements_non_class
  error - Undefined class 'IPdfOcrService'. Try changing the name to the name of an existing class, or creating a class with the name 'IPdfOcrService' - lib\features\text_selection\data\services\text_extraction_service_impl.dart:12:9 - undefined_class
  error - The name 'ExtractedTextPassage' isn't a type, so it can't be used as a type argument. Try correcting the name to an existing type, or defining a type named 'ExtractedTextPassage' - lib\features\text_selection\data\services\text_extraction_service_impl.dart:17:10 - non_type_as_type_argument
warning - The method doesn't override an inherited method. Try updating this class to match the superclass, or removing the override annotation - lib\features\text_selection\data\services\text_extraction_service_impl.dart:17:32 - override_on_non_overriding_member
  error - Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\data\services\text_extraction_service_impl.dart:27:7 - undefined_identifier
  error - Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\data\services\text_extraction_service_impl.dart:48:7 - undefined_identifier
  error - The method 'ExtractedTextPassage' isn't defined for the type 'TextExtractionServiceImpl'. Try correcting the name to the name of an existing method, or defining a method named 'ExtractedTextPassage' - lib\features\text_selection\data\services\text_extraction_service_impl.dart:62:12 - undefined_method
  error - The name 'ExtractedTextPassage' isn't a type, so it can't be used as a type argument. Try correcting the name to an existing type, or defining a type named 'ExtractedTextPassage' - lib\features\text_selection\data\services\text_extraction_service_impl.dart:73:10 - non_type_as_type_argument
warning - The method doesn't override an inherited method. Try updating this class to match the superclass, or removing the override annotation - lib\features\text_selection\data\services\text_extraction_service_impl.dart:73:32 - override_on_non_overriding_member
  error - Undefined class 'OcrScript'. Try changing the name to the name of an existing class, or creating a class with the name 'OcrScript' - lib\features\text_selection\data\services\text_extraction_service_impl.dart:77:5 - undefined_class
  error - Undefined name 'OcrScript'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\data\services\text_extraction_service_impl.dart:77:24 - undefined_identifier
  error - Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\data\services\text_extraction_service_impl.dart:79:5 - undefined_identifier
  error - Undefined name 'OcrStatus'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\data\services\text_extraction_service_impl.dart:89:29 - undefined_identifier
  error - The method 'ExtractedTextPassage' isn't defined for the type 'TextExtractionServiceImpl'. Try correcting the name to the name of an existing method, or defining a method named 'ExtractedTextPassage' - lib\features\text_selection\data\services\text_extraction_service_impl.dart:90:14 - undefined_method
  error - Undefined name 'OcrStatus'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\data\services\text_extraction_service_impl.dart:104:29 - undefined_identifier
  error - The method 'ExtractedTextPassage' isn't defined for the type 'TextExtractionServiceImpl'. Try correcting the name to the name of an existing method, or defining a method named 'ExtractedTextPassage' - lib\features\text_selection\data\services\text_extraction_service_impl.dart:106:12 - undefined_method
warning - The method doesn't override an inherited method. Try updating this class to match the superclass, or removing the override annotation - lib\features\text_selection\data\services\text_extraction_service_impl.dart:119:11 - override_on_non_overriding_member
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\text_selection\domain\services\text_extraction_service.dart:1:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/ocr/domain/models/ocr_page_result.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\text_selection\domain\services\text_extraction_service.dart:1:8 - uri_does_not_exist
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\text_selection\domain\services\text_extraction_service.dart:2:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/text_selection/domain/models/extracted_text_passage.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\text_selection\domain\services\text_extraction_service.dart:2:8 - uri_does_not_exist
  error - The name 'ExtractedTextPassage' isn't a type, so it can't be used as a type argument. Try correcting the name to an existing type, or defining a type named 'ExtractedTextPassage' - lib\features\text_selection\domain\services\text_extraction_service.dart:5:10 - non_type_as_type_argument
  error - The name 'ExtractedTextPassage' isn't a type, so it can't be used as a type argument. Try correcting the name to an existing type, or defining a type named 'ExtractedTextPassage' - lib\features\text_selection\domain\services\text_extraction_service.dart:12:10 - non_type_as_type_argument
  error - Undefined class 'OcrScript'. Try changing the name to the name of an existing class, or creating a class with the name 'OcrScript' - lib\features\text_selection\domain\services\text_extraction_service.dart:16:5 - undefined_class
  error - Undefined name 'OcrScript'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\domain\services\text_extraction_service.dart:16:24 - undefined_identifier
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\text_selection\presentation\cubit\text_selection_cubit.dart:2:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/core/utils/app_logger.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\text_selection\presentation\cubit\text_selection_cubit.dart:2:8 - uri_does_not_exist
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\text_selection\presentation\cubit\text_selection_cubit.dart:3:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/ocr/domain/models/ocr_page_result.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\text_selection\presentation\cubit\text_selection_cubit.dart:3:8 - uri_does_not_exist
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\text_selection\presentation\cubit\text_selection_cubit.dart:4:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/text_selection/domain/services/text_extraction_service.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\text_selection\presentation\cubit\text_selection_cubit.dart:4:8 - uri_does_not_exist
  error - Undefined class 'ITextExtractionService'. Try changing the name to the name of an existing class, or creating a class with the name 'ITextExtractionService' - lib\features\text_selection\presentation\cubit\text_selection_cubit.dart:9:9 - undefined_class
  error - Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\cubit\text_selection_cubit.dart:32:7 - undefined_identifier
  error - Undefined class 'OcrScript'. Try changing the name to the name of an existing class, or creating a class with the name 'OcrScript' - lib\features\text_selection\presentation\cubit\text_selection_cubit.dart:45:5 - undefined_class
  error - Undefined name 'OcrScript'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\cubit\text_selection_cubit.dart:45:24 - undefined_identifier
  error - Undefined name 'AppLogger'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\cubit\text_selection_cubit.dart:63:7 - undefined_identifier
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\text_selection\presentation\cubit\text_selection_state.dart:2:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/text_selection/domain/models/extracted_text_passage.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\text_selection\presentation\cubit\text_selection_state.dart:2:8 - uri_does_not_exist
  error - Undefined class 'ExtractedTextPassage'. Try changing the name to the name of an existing class, or creating a class with the name 'ExtractedTextPassage' - lib\features\text_selection\presentation\cubit\text_selection_state.dart:23:9 - undefined_class
  error - Undefined class 'ExtractedTextPassage'. Try changing the name to the name of an existing class, or creating a class with the name 'ExtractedTextPassage' - lib\features\text_selection\presentation\cubit\text_selection_state.dart:32:5 - undefined_class
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:1:1 - deprecated_member_use
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:4:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/core/constants/app_colors.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:4:8 - uri_does_not_exist
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:5:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/core/theme/neumorphic_decorations.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:5:8 - uri_does_not_exist
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:6:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/core/widgets/neumorphic_button.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:6:8 - uri_does_not_exist
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:7:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/text_selection/presentation/cubit/text_selection_cubit.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:7:8 - uri_does_not_exist
   info - The imported package 'reader' isn't a dependency of the importing package. Try adding a dependency for 'reader' in the 'pubspec.yaml' file - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:8:8 - depend_on_referenced_packages
  error - Target of URI doesn't exist: 'package:reader/features/text_selection/presentation/cubit/text_selection_state.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:8:8 - uri_does_not_exist
  error - Undefined class 'TextSelectionCubit'. Try changing the name to the name of an existing class, or creating a class with the name 'TextSelectionCubit' - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:11:9 - undefined_class
  error - Undefined class 'TextSelectionCubit'. Try changing the name to the name of an existing class, or creating a class with the name 'TextSelectionCubit' - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:22:14 - undefined_class
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:29:33 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:29:55 - undefined_identifier
  error - The name 'TextSelectionSuccess' isn't defined, so it can't be used in an 'is' expression. Try changing the name to the name of an existing type, or creating a type with the name 'TextSelectionSuccess' - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:51:47 - type_test_with_undefined_name
  error - The name 'TextSelectionSuccess' isn't a type, so it can't be used in an 'as' expression. Try changing the name to the name of an existing type, or creating a type with the name 'TextSelectionSuccess' - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:52:34 - cast_to_non_type
warning - Dead code. Try removing the code, or fixing the code before it so that it can be reached - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:53:11 - dead_code
  error - The name 'TextSelectionCubit' isn't a type, so it can't be used as a type argument. Try correcting the name to an existing type, or defining a type named 'TextSelectionCubit' - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:68:24 - non_type_as_type_argument
  error - The name 'TextSelectionState' isn't a type, so it can't be used as a type argument. Try correcting the name to an existing type, or defining a type named 'TextSelectionState' - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:68:44 - non_type_as_type_argument
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:83:37 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:83:59 - undefined_identifier
  error - The name 'TextSelectionLoading' isn't defined, so it can't be used in an 'is' expression. Try changing the name to the name of an existing type, or creating a type with the name 'TextSelectionLoading' - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:90:28 - type_test_with_undefined_name
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:97:31 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:98:31 - undefined_identifier
  error - The property 'message' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:102:31 - unchecked_use_of_nullable_value
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:107:33 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:108:33 - undefined_identifier
warning - Dead code. Try removing the code, or fixing the code before it so that it can be reached - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:115:26 - dead_code
  error - The name 'TextSelectionError' isn't defined, so it can't be used in an 'is' expression. Try changing the name to the name of an existing type, or creating a type with the name 'TextSelectionError' - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:115:35 - type_test_with_undefined_name
  error - The property 'message' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:126:31 - unchecked_use_of_nullable_value
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:131:33 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:132:33 - undefined_identifier
  error - The method 'NeumorphicButton' isn't defined for the type '_TextSelectionSheetState'. Try correcting the name to the name of an existing method, or defining a method named 'NeumorphicButton' - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:136:23 - undefined_method
  error - The name 'TextSelectionSuccess' isn't defined, so it can't be used in an 'is' expression. Try changing the name to the name of an existing type, or creating a type with the name 'TextSelectionSuccess' - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:143:35 - type_test_with_undefined_name
  error - The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:151:33 - unchecked_use_of_nullable_value
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:156:33 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:157:33 - undefined_identifier
  error - The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:161:33 - unchecked_use_of_nullable_value
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:168:35 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:169:35 - undefined_identifier
  error - The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:181:36 - unchecked_use_of_nullable_value
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:184:45 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:185:45 - undefined_identifier
  error - The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:190:31 - unchecked_use_of_nullable_value
  error - The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:194:40 - unchecked_use_of_nullable_value
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:197:39 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:198:39 - undefined_identifier
  error - Undefined name 'NeumorphicDecorations'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:213:31 - undefined_identifier
  error - Undefined name 'NeumorphicShape'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:215:28 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:225:39 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:225:59 - undefined_identifier
  error - The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:237:27 - unchecked_use_of_nullable_value
  error - The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:238:27 - unchecked_use_of_nullable_value
  error - The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:239:31 - unchecked_use_of_nullable_value
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:250:33 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:251:33 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:260:35 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:261:35 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:273:31 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:274:31 - undefined_identifier
  error - The property 'passage' can't be unconditionally accessed because the receiver can be 'null'. Try making the access conditional (using '?.') or adding a null check to the target ('!') - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:278:31 - unchecked_use_of_nullable_value
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:283:33 - undefined_identifier
  error - Undefined name 'AppColors'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:284:33 - undefined_identifier
  error - Undefined name 'NeumorphicButton'. Try correcting the name to one that is defined, or defining the name - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:298:21 - undefined_identifier
  error - The method 'NeumorphicButton' isn't defined for the type '_TextSelectionSheetState'. Try correcting the name to the name of an existing method, or defining a method named 'NeumorphicButton' - lib\features\text_selection\presentation\widgets\text_selection_sheet.dart:319:30 - undefined_method
   info - 'package:flutter/material.dart' is deprecated and shouldn't be used. Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre. Try replacing the use of the deprecated member with the replacement - lib\main.dart:1:1 - deprecated_member_use

170 issues found. (ran in 14.1s)
```
