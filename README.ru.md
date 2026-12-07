[English](README.md)

# KeepShell.Localization

[![Проверка каталогов](https://github.com/TheVSAKeeper/KeepShell.Localization/actions/workflows/catalogs.yml/badge.svg?branch=master)](https://github.com/TheVSAKeeper/KeepShell.Localization/actions/workflows/catalogs.yml)

Здесь хранятся каталоги переводов KeepShell. Любой переводчик может предложить изменения через pull request.

## Как перевести KeepShell

1. Откройте `<проект>/Localization/` в `KeepShell`, `KeepShell.Agents`, `KeepShell.Updates` или `KeepShell.Updates.Wpf`.
2. Возьмите английский текст из `Strings.json`. Измените `Strings.<культура>.json` или создайте файл с тегом культуры, например `de` или `pt-BR`. Сохраните исходные ключи и аргументы вроде `{0}`. Можно прислать частичный перевод. Для пропущенных строк интерфейс покажет английский текст.
3. Переводите отображаемые события журнала в `Logs.<культура>.json`. Сверяйте идентификаторы событий и имена полей вроде `{Count}` с `LogFields.json`.
4. Запустите `pwsh -NoProfile -File ./scripts/check-catalogs.ps1 -UpdateReadme`. Она же обновит таблицу состояния ниже. Та же проверка запускается на pull request. Переводите значения, предназначенные для показа. Если в отчёте встретился токен протокола или исходный текст исключения, уточните у сопровождающих, какая строка отображается в интерфейсе. Текст протокола и исходный текст исключений остаются английскими.

См. [правила участия](CONTRIBUTING.ru.md), [API для приложения](docs/catalogs.ru.md) и [диагностики сборки](docs/diagnostics.ru.md).

## Состояние переводов

Таблица учитывает переведённые строки интерфейса и сообщения журнала во всех четырёх проектах. Группа склонений считается одной строкой. Таблицу обновляет `check-catalogs.ps1 -UpdateReadme`, а проверка падает, пока таблица устарела.

<!-- translation-status:start -->
| Язык | Переведено | Формы CLDR |
| --- | ---: | --- |
| English (`en`) (исходный) | 100% | `one`, `other` |
| русский (`ru`) | 100% | `one`, `few`, `many` |
<!-- translation-status:end -->

## Благодарности

Часть английского текста каталогов взята из перевода [demoded](https://github.com/demoded), присланного в SpaceSnoop в [pull request №19](https://github.com/MaxNagibator/SpaceSnoop/pull/19).

## Лицензия

Каталоги и инструменты распространяются по [лицензии MIT](LICENSE).
