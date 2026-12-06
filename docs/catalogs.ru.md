[English](catalogs.md)

# Каталоги приложения

Пакет KeepShell.Localization компилирует каталоги в свойства C# для .NET 10 и 11. Он работает в проектах с WPF и без него.

## Строки интерфейса

Добавьте ссылку на пакет в проект, которому принадлежат тексты. Рядом с файлом проекта создайте `Localization/Strings.json`. Этот английский каталог задаёт полный набор ключей. Для перевода добавьте `Strings.<культура>.json`, например `Strings.fr.json` или `Strings.fr-CA.json`.

```json
{
  "Scan.Start": "Start scan",
  "Scan.Summary": "{0:N0} files in {1}"
}
```

Внутренний класс `Strings` в пространстве имён `<RootNamespace>.Localization` заменяет точки в ключах подчёркиваниями. Его свойства доступны в C# и XAML того же проекта.

```csharp
var action = Strings.Scan_Start;
var summary = Strings.Format_Scan_Summary(count, directory);
```

```xml
<Button xmlns:l="clr-namespace:Example.Localization"
        Content="{x:Static l:Strings.Scan_Start}" />
```

Сохраняйте набор аргументов с нумерацией от нуля. Их порядок может меняться. Для литеральных скобок в форматных строках используйте `{{` и `}}`. Неизвестный ключ приводит к ошибке, а пропущенный перевод даёт предупреждение KSL002. Интерфейс покажет английскую строку. Генератор выбирает каталог точной или ближайшей родительской культуры, например `fr-CA`, затем `fr`.

## Склонение после целых чисел

Соберите формы под одним ключом с окончанием `.plural.<категория>`. В английском каталоге используются `one` и `other`.

```json
{
  "Scan.Files.plural.one": "{0:N0} file",
  "Scan.Files.plural.other": "{0:N0} files"
}
```

В `Strings.pl.json` для того же ключа понадобятся `one`, `few` и `many`.

```json
{
  "Scan.Files.plural.one": "{0:N0} plik",
  "Scan.Files.plural.few": "{0:N0} pliki",
  "Scan.Files.plural.many": "{0:N0} plików"
}
```

Вызовите `Strings.Format_Scan_Files(count)`. Метод выбирает форму по культуре каталога и модулю целого числа. В `{0}` он подставляет число в системном формате. Дополнительные аргументы начинаются с `{1}`. Если нужно вернуть только слово, опустите аргументы во всех формах.

Сверьтесь с [категориями Unicode CLDR для целых чисел](https://www.unicode.org/cldr/charts/48/supplemental/language_plural_rules.html). Для переведённой группы нужны все категории, которые культура использует для целых чисел. Компилятор перечислит их в сообщении [KSL006](diagnostics.ru.md#ksl006). Если пропущена вся группа, KSL002 сообщит об этом, а интерфейс применит английские формы и правила. Для культуры, которой нет в таблице CLDR, действуют правила английского.

Если приложение хранит формы отдельно, имя категории возвращает `KeepShell.Localization.PluralRules.Select(count, culture)`. Без аргумента культуры метод использует текущий язык интерфейса.

## Выбор языка и миграция настроек

Список `<RootNamespace>.Localization.CatalogLanguages.Available` содержит теги из каталогов проекта и `en-US` для английского языка. Для ядра KeepShell это `KeepShell.Localization.CatalogLanguages.Available`. Если приложение предлагает языки из нескольких сборок, объедините списки тегов без повторов. Покажите `CultureInfo.GetCultureInfo(tag).NativeName` и отдельную опцию языка системы.

Прочитайте строку из прежнего ключа настройки. Вызовите `UiLanguage.InitializePreference(savedValue)` до загрузки локализованных строк и XAML. Метод принимает тег культуры, `System`/`English`/`Russian` и числовые значения `0`/`1`/`2`. Чтобы узнать выбранный тег для экрана настроек, вызовите `UiLanguage.NormalizePreference(savedValue)`.

```csharp
var selectedTag = UiLanguage.NormalizePreference(settings.GetStringValue("ui_language"));
UiLanguage.InitializePreference(selectedTag);
var availableTags = KeepShell.Localization.CatalogLanguages.Available;
```

При смене языка сохраните тег культуры и перезапустите приложение. Для языка системы удалите настройку или сохраните пустое значение. Культура интерфейса фиксируется до конца процесса. Форматы чисел и дат определяет `CurrentCulture`. Перегрузка с `AppLanguage` доступна для существующих вызовов.

## События журнала и исключения

Назначьте методу `LoggerMessage` уникальный в сборке числовой `EventId` и английский шаблон. Добавьте переводы для показа с теми же именованными полями в `Logs.<культура>.json`.

```json
{ "42": "Проверено файлов: {Count:N0}" }
```

В начале работы зарегистрируйте каталог через `LogTranslations.Register(CompiledLogTemplates.Find)`. Каталог ищет шаблон по культуре интерфейса, категории и идентификатору события. Категорию задаёт параметр `ILogger<T>` или тип, где объявлен метод. Используйте логгер этой категории. Если перевода нет, страница логов покажет исходное сообщение. В файл пишется исходное английское событие.

Пишите сообщения исключений и машинного протокола английскими литералами. Для протокольных значений используйте `CultureInfo.InvariantCulture`. Если приложение показывает исключение пользователю, сохраните перевод через `WithDisplayMessage` и прочитайте его через `GetDisplayMessage`.

При наличии каталогов активируется анализатор кириллических литералов. `KeepShellLocalizationEnabled` включает его явно. Для проверки разметки вызовите `LocalizedMarkupRule.Find` из теста проекта с пакетом KeepShell.Testing.
