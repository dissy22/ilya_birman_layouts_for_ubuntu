# Типографские раскладки Ильи Бирмана для Ubuntu

Русская и английская [типографская раскладка Ильи Бирмана](http://ilyabirman.ru/projects/typography-layout/) (версия 3.4) для Ubuntu: «типографские» кавычки, тире, неразрывные пробелы и десятки других символов на правом <kbd>Alt</kbd> (AltGr).

**Протестировано на Ubuntu 24.04 LTS (GNOME 46, Wayland).**

Это исправленный форк [neochief/birman-typography-layouts-for-ubuntu](https://github.com/neochief/birman-typography-layouts-for-ubuntu): установка одной командой, без «поломанного» `gsettings`, с идемпотентным установщиком и самопроверкой.

![Снимок экрана](https://raw.githubusercontent.com/neochief/birman-typography-layouts-for-ubuntu/master/_keyboard/snapshot.png)

## Установка

Одна строка:

```bash
sudo bash -c "$(curl -fsSL https://raw.githubusercontent.com/dissy22/ilya_birman_layouts_for_ubuntu/main/install.sh)"
```

Скрипт самодостаточный: ничего не клонирует и не качает, кроме самого себя.

**После установки обязательно выйдите из сессии и войдите снова.** `gnome-shell` читает список раскладок из `evdev.xml` только при старте — без перезахода новые варианты молча игнорируются. На Wayland перезапустить оболочку без выхода из сессии нельзя, а `killall gnome-shell` уронит сессию вместе с открытыми приложениями.

### Что делает установщик

1. Дописывает блоки `typo-birman-en` / `typo-birman-ru` в `/usr/share/X11/xkb/symbols/{us,ru}`.
2. Регистрирует варианты в `/usr/share/X11/xkb/rules/evdev.xml` и `evdev.lst`.
3. Включает AltGr (`lv3:ralt_switch`) и выставляет раскладки `us+typo-birman-en`, `ru+typo-birman-ru` — **от имени пользователя, вызвавшего `sudo`**, а не root.
4. Повторный запуск ничего не дублирует.

### Опции

```bash
# сразу включить переключение раскладок по Shift+Alt (как в Windows)
sudo BIRMAN_ALT_SHIFT=1 bash -c "$(curl -fsSL https://raw.githubusercontent.com/dissy22/ilya_birman_layouts_for_ubuntu/main/install.sh)"
```

## Проверка

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/dissy22/ilya_birman_layouts_for_ubuntu/main/verify.sh)"
```

Скрипт проверяет наличие файлов, регистрацию вариантов, настройки GNOME и компилирует keymap через `libxkbcommon` — ту же библиотеку, которой пользуется Wayland-сессия. Пятый пункт подсказывает, применены ли раскладки в текущей сессии.

Быстрая ручная проверка после перезахода: <kbd>AltGr</kbd>+<kbd>E</kbd> (англ.) и <kbd>AltGr</kbd>+<kbd>У</kbd> (рус.) должны давать **€**.

## Как пользоваться

| Комбинация | Символ |
|---|---|
| <kbd>AltGr</kbd>+<kbd>E</kbd> / <kbd>AltGr</kbd>+<kbd>У</kbd> | € |
| <kbd>AltGr</kbd>+<kbd>С</kbd> | © |
| <kbd>AltGr</kbd>+<kbd>Shift</kbd>+<kbd>С</kbd> | ¢ |
| <kbd>AltGr</kbd>+<kbd>-</kbd> | — (тире) |
| <kbd>AltGr</kbd>+<kbd>Shift</kbd>+<kbd>-</kbd> | – (короткое тире) |
| <kbd>AltGr</kbd>+<kbd>,</kbd> / <kbd>AltGr</kbd>+<kbd>.</kbd> | « » |

Акценты и ударения набираются «мёртвыми клавишами». Например, чтобы получить **ў**, нажмите и отпустите <kbd>AltGr</kbd>+<kbd>Shift</kbd>+<kbd>й</kbd>, затем <kbd>у</kbd>.

Полная карта клавиш — в [интерактивной раскладке](https://neochief.github.io/birman-typography-layouts-for-ubuntu/_keyboard/) и на [сайте автора](http://ilyabirman.ru/projects/typography-layout/).

## Почему оригинальный скрипт не работал

Оригинальный `install.sh` на современных Ubuntu (22.04/24.04, GNOME + Wayland) не даёт результата по трём причинам:

1. **`gsettings` уходил в root.** README предлагает `sudo install.sh`, а внутри скрипта `gsettings` вызывается без `sudo` — в расчёте на обычного пользователя. При запуске целиком под `sudo` настройки записывались в dconf суперпользователя, и в вашей сессии раскладки не появлялись вообще. Здесь `gsettings` выполняется от имени `SUDO_USER`.
2. **Нужен перезаход.** Даже с правильными настройками `gnome-shell` не видит варианты, добавленные в `evdev.xml` после старта сессии.
3. **Дубль `default`.** Блоки объявлялись как `partial default alphanumeric_keys`, а в `symbols/us` и `symbols/ru` уже есть раскладка по умолчанию. `xkbcomp` ругался `Multiple default components in us / Using basic, ignoring typo-birman-en`. Здесь `default` убран.

Дополнительно починены: интерактивный `read` в конце (ломал неинтерактивный запуск) и баг `|` вместо `||` в условии установки Shift+Alt.

## Важно знать

- Установщик **заменяет** текущий список раскладок на `us+typo-birman-en` и `ru+typo-birman-ru`. Если нужна ещё одна (например, британская), добавьте её после установки:
  ```bash
  gsettings set org.gnome.desktop.input-sources sources \
    "[('xkb', 'us+typo-birman-en'), ('xkb', 'ru+typo-birman-ru'), ('xkb', 'gb')]"
  ```
- Обновление пакета `xkb-data` затирает правки в `/usr/share/X11/xkb`. После такого обновления просто запустите установщик ещё раз.

## Откат

```bash
# вернуть раскладки (подставьте свои)
gsettings reset org.gnome.desktop.input-sources xkb-options
gsettings set org.gnome.desktop.input-sources sources "[('xkb', 'us')]"

# убрать правки из системных файлов xkb
sudo apt install --reinstall xkb-data
```

## Благодарности

Раскладка — [Илья Бирман](http://ilyabirman.ru/projects/typography-layout/). Адаптация для Ubuntu — [neochief](https://github.com/neochief/birman-typography-layouts-for-ubuntu). Здесь — исправления установки для актуальных Ubuntu.
