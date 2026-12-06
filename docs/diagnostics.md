[Русский](diagnostics.ru.md)

# Localization diagnostics

## KSL001

Check the JSON syntax. The root must be an object with unique keys and string values. Include one catalog of each kind per valid culture tag. After replacing dots with underscores, each UI key must be a valid and unique C# member name.

## KSL002

An unknown key in a translation is an error. Check the key against `Strings.json`. A missing translation is a warning. The interface displays the English value.

## KSL003

Keep the same placeholders in the original and translation. UI strings use positional arguments such as `{0:N0}`. Log events use named fields such as `{Count:N0}`. Their order may differ.

## KSL004

Assign unique numeric event IDs to `LoggerMessage` methods. A translated log key must correspond to one event in the same assembly. The public check uses `LogFields.json` for event IDs and their named fields.

## KSL005

Move user-visible C# literals to the UI catalogs. Keep the original log template in English and add translations for display to the culture's log catalog. Keep machine protocol and raw exception text in English.

## KSL006

Find the plural group and culture in the error message. Add the missing `.plural.<category>` entries and remove categories outside the listed set. The compiler checks the categories used for whole numbers in that culture. The public script checks key names and placeholders, while the build checks the required set. See [catalog plurals](catalogs.md#plurals-for-whole-numbers).
