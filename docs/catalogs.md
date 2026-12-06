[Русский](catalogs.ru.md)

# Application catalogs

The KeepShell.Localization package compiles catalogs into C# properties for .NET 10 and 11. It works with and without WPF.

## UI strings

Reference the package and create `Localization/Strings.json` next to the project file. This English catalog defines the keys. Add translated values in `Strings.<culture>.json`, for example `Strings.fr.json` or `Strings.fr-CA.json`.

```json
{
  "Scan.Start": "Start scan",
  "Scan.Summary": "{0:N0} files in {1}"
}
```

The internal `Strings` class in `<RootNamespace>.Localization` replaces dots in keys with underscores. You can use its properties in C# and from XAML in the same project.

```csharp
var action = Strings.Scan_Start;
var summary = Strings.Format_Scan_Summary(count, directory);
```

```xml
<Button xmlns:l="clr-namespace:Example.Localization"
        Content="{x:Static l:Strings.Scan_Start}" />
```

Preserve the set of zero-based format arguments. You can change their order. Write literal braces as `{{` and `}}` in format strings. An unknown key is an error. A missing translation produces a KSL002 warning and uses the English value. The generator selects the exact UI culture catalog or the closest parent catalog, for example `fr-CA` then `fr`.

## Plurals for whole numbers

Group the forms under one key followed by `.plural.<category>`. The English catalog uses `one` and `other`.

```json
{
  "Scan.Files.plural.one": "{0:N0} file",
  "Scan.Files.plural.other": "{0:N0} files"
}
```

In `Strings.pl.json`, the same group uses `one`, `few` and `many`.

```json
{
  "Scan.Files.plural.one": "{0:N0} plik",
  "Scan.Files.plural.few": "{0:N0} pliki",
  "Scan.Files.plural.many": "{0:N0} plików"
}
```

Call `Strings.Format_Scan_Files(count)`. It selects the form using the catalog's culture and the absolute value of the signed integer. Argument `{0}` is the count, formatted using the system number format. Additional arguments start at `{1}`. To return just the word, omit placeholders from all forms.

Use the [Unicode CLDR cardinal categories for integers](https://www.unicode.org/cldr/charts/48/supplemental/language_plural_rules.html). A translated group must have every category used for whole numbers in its culture. The compiler reports the expected set in [KSL006](diagnostics.md#ksl006). When the entire group is missing, KSL002 reports it and formatting falls back to the English forms and rules. A culture absent from the CLDR table uses the English rules.

Applications that hold their own forms can call `KeepShell.Localization.PluralRules.Select(count, culture)` to get the category name. The culture argument defaults to the current UI language.

## Choose a language and migrate settings

Use `<RootNamespace>.Localization.CatalogLanguages.Available`, a read-only list of UI culture tags plus `en-US` for English. For KeepShell core this is `KeepShell.Localization.CatalogLanguages.Available`. Combine and deduplicate the lists for every assembly the app supports. Display `CultureInfo.GetCultureInfo(tag).NativeName` and offer a separate system-language choice.

Read the raw setting under the same key the app previously used. Call `UiLanguage.InitializePreference(savedValue)` before loading localized strings or XAML. It reads culture tags, `System`/`English`/`Russian`, and their numeric representations `0`/`1`/`2`. `UiLanguage.NormalizePreference(savedValue)` gives the normalized selection for a settings screen.

```csharp
var selectedTag = UiLanguage.NormalizePreference(settings.GetStringValue("ui_language"));
UiLanguage.InitializePreference(selectedTag);
var availableTags = KeepShell.Localization.CatalogLanguages.Available;
```

On applying a new setting, save the tag and restart. Remove the setting or store an empty value for the system language. The UI culture is fixed for the process. Number and date formats follow `CurrentCulture`. The earlier `AppLanguage` overload remains available.

## Log events and exceptions

Give `LoggerMessage` an assembly-unique numeric `EventId` and an English template. Add translated display templates in `Logs.<culture>.json` with the same named fields as the original.

```json
{ "42": "Files checked: {Count:N0}" }
```

Call `LogTranslations.Register(CompiledLogTemplates.Find)` at startup. The generated lookup uses UI culture, category and event ID. The category comes from the `ILogger<T>` parameter or the declaring type. Use a logger of that category. If there is no translated template, the log viewer uses the original message. Log files record the original English event.

Keep protocol and exception messages as English literals. Use `CultureInfo.InvariantCulture` for protocol values. For an exception shown in the UI, attach a display string with `WithDisplayMessage` and read it with `GetDisplayMessage`.

Catalogs opt the project into the Cyrillic literal analyzer. `KeepShellLocalizationEnabled` can also enable it explicitly. To check XAML markup, call `LocalizedMarkupRule.Find` from a test project that references KeepShell.Testing.
