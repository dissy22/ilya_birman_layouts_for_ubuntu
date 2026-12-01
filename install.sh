#!/usr/bin/env bash
#
# Типографские раскладки Ильи Бирмана для Ubuntu (GNOME / Wayland / X11).
# Протестировано на Ubuntu 24.04 LTS (GNOME 46, Wayland).
#
# Установка одной строкой:
#   sudo bash -c "$(curl -fsSL https://raw.githubusercontent.com/dissy22/ilya_birman_layouts_for_ubuntu/main/install.sh)"
#
# Это исправленная версия install.sh из
# neochief/birman-typography-layouts-for-ubuntu. Что было сломано в оригинале
# и почему на 22.04/24.04 «скрипт не срабатывает»:
#
#   1. README предлагал запускать весь скрипт через sudo. Внутри же вызовы
#      gsettings идут без sudo, в расчёте на обычного пользователя. В итоге
#      под sudo они писали в dconf суперпользователя, и в вашей сессии
#      раскладки не появлялись вообще. Здесь gsettings применяется от имени
#      пользователя, вызвавшего sudo (SUDO_USER).
#   2. Оригинал интерактивно спрашивал про Shift+Alt через `read`, что ломает
#      неинтерактивный запуск, и содержал баг `|` вместо `||` в условии.
#   3. Блоки xkb_symbols объявлялись как `partial default alphanumeric_keys`.
#      В файлах us/ru уже есть раскладка по умолчанию, из-за второго `default`
#      xkbcomp пишет "Multiple default components in us / Using basic,
#      ignoring typo-birman-en". Здесь `default` убран.
#   4. Добавлена идемпотентность: повторный запуск ничего не дублирует.
#
# После установки ОБЯЗАТЕЛЬНО выйдите из сессии и войдите снова: gnome-shell
# читает список раскладок из evdev.xml только при старте.
#
# Переменные окружения (для отладки):
#   XKB_ROOT=/путь        — работать с копией дерева xkb вместо системного
#   SKIP_GSETTINGS=1      — не трогать настройки GNOME
#   BIRMAN_ALT_SHIFT=1    — сразу включить переключение раскладок по Shift+Alt

set -euo pipefail

XKB_ROOT="${XKB_ROOT:-/usr/share/X11/xkb}"
SYM_US="$XKB_ROOT/symbols/us"
SYM_RU="$XKB_ROOT/symbols/ru"
RULES_XML="$XKB_ROOT/rules/evdev.xml"
RULES_LST="$XKB_ROOT/rules/evdev.lst"

if [ -t 1 ]; then
    C_OK=$'\033[32m'; C_ERR=$'\033[31m'; C_WARN=$'\033[33m'; C_DIM=$'\033[2m'; C_OFF=$'\033[0m'
else
    C_OK=; C_ERR=; C_WARN=; C_DIM=; C_OFF=
fi
ok()   { printf '  %sok%s %s\n' "$C_OK" "$C_OFF" "$*"; }
info() { printf '  %s%s%s\n' "$C_DIM" "$*" "$C_OFF"; }
die()  { printf '%sОшибка:%s %s\n' "$C_ERR" "$C_OFF" "$*" >&2; exit 1; }

if [ "$(id -u)" -ne 0 ]; then
    die "нужны права root. Запустите: sudo bash $0"
fi

for f in "$SYM_US" "$SYM_RU" "$RULES_XML" "$RULES_LST"; do
    [ -f "$f" ] || die "не найден $f (xkb-data установлен?)"
done

# --------------------------------------------------------------------------
# Пользователь графической сессии, которому применим gsettings
# --------------------------------------------------------------------------
resolve_user() {
    local u="${SUDO_USER:-}" d uid name
    if [ -n "$u" ] && [ "$u" != root ]; then printf '%s' "$u"; return 0; fi
    for d in /run/user/*/; do
        uid=$(basename "$d")
        [ -S "$d/bus" ] || continue
        pgrep -u "$uid" -x gnome-shell >/dev/null 2>&1 || continue
        name=$(getent passwd "$uid" | cut -d: -f1)
        [ -n "$name" ] && { printf '%s' "$name"; return 0; }
    done
    return 1
}

# --------------------------------------------------------------------------
# 1. Блоки раскладок в symbols/us и symbols/ru
# --------------------------------------------------------------------------
echo "== Раскладки xkb =="

if grep -q 'xkb_symbols "typo-birman-en"' "$SYM_US"; then
    info "symbols/us: typo-birman-en уже установлен"
else
    printf '\n' >> "$SYM_US"
    cat >> "$SYM_US" <<'BIRMAN_EN_EOF'
partial alphanumeric_keys
xkb_symbols "typo-birman-en" {
    name[Group1]= "English (Typographic by Ilya Birman)";

    // 1st keyboard row
    key <TLDE> { [             grave,	       asciitilde,              NoSymbol,             dead_grave ] }; // "~"
    key <AE01> { [                 1,            exclam,           onesuperior,             exclamdown ] }; // "1""
    key <AE02> { [                 2,                at,           twosuperior,                onehalf ] }; // "2"
    key <AE03> { [                 3,        numbersign,         threesuperior,               onethird ] }; // "3"
    key <AE04> { [                 4,            dollar,                dollar,             onequarter ] }; // "4"
    key <AE05> { [                 5,           percent,                 U2030,               NoSymbol ] }; // "5" // U+2030 PER MILLE SIGN (‰)
    key <AE06> { [                 6,       asciicircum,               uparrow,        dead_circumflex ] }; // "6"
    key <AE07> { [                 7,         ampersand,             ampersand,           questiondown ] }; // "7" // +&
    key <AE08> { [                 8,          asterisk,              infinity,              oneeighth ] }; // "8" // +S⅛
    key <AE09> { [                 9,         parenleft,             leftarrow,               NoSymbol ] }; // "9"
    key <AE10> { [                 0,        parenright,            rightarrow,               NoSymbol ] }; // "0"
    key <AE11> { [             minus,        underscore,                emdash,                 endash ] }; // "-"
    key <AE12> { [             equal,              plus,              notequal,              plusminus ] }; // "="

    // 2nd keyboard row
    key <AD01> { [                 q,                 Q,              NoSymbol,             dead_breve  ] }; // "q"
    key <AD02> { [                 w,                 W,              NoSymbol,               NoSymbol  ] }; // "w"
    key <AD03> { [                 e,                 E,              EuroSign,               NoSymbol  ] }; // "e"
    key <AD04> { [                 r,                 R,            registered,         dead_abovering  ] }; // "r"
    key <AD05> { [                 t,                 T,             trademark,               NoSymbol  ] }; // "t"
    key <AD06> { [                 y,                 Y,                 U0463,                  U0462  ] }; // "y" // U+0463 CYRILLIC SMALL LETTER YAT // U+0462 CYRILLIC CAPITAL LETTER YAT
    key <AD07> { [                 u,                 U,                 U0475,                  U0474  ] }; // "u" // U+0475 CYRILLIC SMALL LETTER IZHITSA // U+0474 CYRILLIC CAPITAL LETTER IZHITSA
    key <AD08> { [                 i,                 I,           Ukrainian_i,            Ukrainian_I  ] }; // "i"
    key <AD09> { [                 o,                 O,                 U0473,                  U0472  ] }; // "o" // U+0473 CYRILLIC SMALL LETTER FITA // U+0472 CYRILLIC CAPITAL LETTER FITA
    key <AD10> { [                 p,                 P,                 acute,            doubleacute  ] }; // "p"
    key <AD11> { [       bracketleft,         braceleft,           bracketleft,              braceleft  ] }; // "["
    key <AD12> { [      bracketright,        braceright,          bracketright,             braceright  ] }; // "]"

    // 3rd keyboard row
    key <AC01> { [                 a,                 A,                 U2248,                 U2318  ] }; // "a" // U+2248 ALMOST EQUAL TO // U+2318 PLACE OF INTEREST SIGN
    key <AC02> { [                 s,                 S,               section,              NoSymbol  ] }; // "s"
    key <AC03> { [                 d,                 D,                degree,                 U2300  ] }; // "d" // U+2300 DIAMETER SIGN
    key <AC04> { [                 f,                 F,              sterling,              NoSymbol  ] }; // "f"
    key <AC05> { [                 g,                 G,                 U20B4,              NoSymbol  ] }; // "g" // +₴ // U+20b4 UKRAINIAN HRIVNYA
    key <AC06> { [                 h,                 H,                 U20BD,              NoSymbol  ] }; // "h" // U+20BD RUSSIAN RUBLE
    key <AC07> { [                 j,                 J,    doublelowquotemark,    singlelowquotemark  ] }; // "j" // +S‚
    key <AC08> { [                 k,                 K,   leftdoublequotemark,   leftsinglequotemark  ] }; // "k"
    key <AC09> { [                 l,                 L,  rightdoublequotemark,  rightsinglequotemark  ] }; // "l"
    key <AC10> { [         semicolon,	            colon,   leftsinglequotemark,        dead_diaeresis  ] }; // ";"
    key <AC11> { [        apostrophe,	         quotedbl,  rightsinglequotemark,              NoSymbol  ] }; // "'"
    key <LSGT> { [         backslash,               bar,              NoSymbol,              NoSymbol  ] }; // "\"

    // 4th keyboard row
    key <BKSL> { [         backslash,               bar,              NoSymbol,              NoSymbol  ] };
    key <AB01> { [                 z,                 Z,              NoSymbol,          dead_cedilla  ] }; // "z"
    key <AB02> { [                 x,                 X,              multiply,                 U22C5  ] }; // "x" // U+22C5 DOT OPERATOR (·)
    key <AB03> { [                 c,                 C,             copyright,                  cent  ] }; // "c"
    key <AB04> { [                 v,                 V,             downarrow,            dead_caron  ] }; // "v"
    key <AB05> { [                 b,                 B,                 U03B2,                 U03B1  ] }; // "b" // +β +Sα // U+03B2 GREEK SMALL LETTER BETA // U+03B1 GREEK SMALL LETTER ALPHA
    key <AB06> { [                 n,                 N,              NoSymbol,            dead_tilde  ] }; // "n"
    key <AB07> { [                 m,                 M,                 U2212,    enfilledcircbullet  ] }; // "m" // U+2212 MINUS SIGN (−)
    key <AB08> { [             comma,         	   less,         guillemotleft,                  less  ] }; // "," // +S<
    key <AB09> { [            period,         	greater,        guillemotright,               greater  ] }; // "." // +S>
    key <AB10> { [             slash,          question,              division,            dead_acute  ] }; // "/" // +÷

    // 5th keyboard row
    key <SPCE> { [             space,             space,          nobreakspace,          nobreakspace  ] }; // " "
};
BIRMAN_EN_EOF
    ok "symbols/us: добавлен typo-birman-en"
fi

if grep -q 'xkb_symbols "typo-birman-ru"' "$SYM_RU"; then
    info "symbols/ru: typo-birman-ru уже установлен"
else
    printf '\n' >> "$SYM_RU"
    cat >> "$SYM_RU" <<'BIRMAN_RU_EOF'
partial alphanumeric_keys
xkb_symbols "typo-birman-ru" {
    name[Group1]= "Russian (Typographic by Ilya Birman)";

    // 1st keyboard row
    key <TLDE> { [       Cyrillic_io,       Cyrillic_IO,              NoSymbol,             dead_grave ] }; // "~"
    key <AE01> { [                 1,            exclam,           onesuperior,             exclamdown ] }; // "1""
    key <AE02> { [                 2,          quotedbl,           twosuperior,                onehalf ] }; // "2"
    key <AE03> { [                 3,        numerosign,         threesuperior,               onethird ] }; // "3"
    key <AE04> { [                 4,         semicolon,                dollar,             onequarter ] }; // "4"
    key <AE05> { [                 5,           percent,                 U2030,               NoSymbol ] }; // "5" // U+2030 PER MILLE SIGN (‰)
    key <AE06> { [                 6,             colon,               uparrow,        dead_circumflex ] }; // "6"
    key <AE07> { [                 7,          question,             ampersand,           questiondown ] }; // "7" // +&
    key <AE08> { [                 8,          asterisk,              infinity,              oneeighth ] }; // "8" // +S⅛
    key <AE09> { [                 9,         parenleft,             leftarrow,               NoSymbol ] }; // "9"
    key <AE10> { [                 0,        parenright,            rightarrow,               NoSymbol ] }; // "0"
    key <AE11> { [             minus,        underscore,                emdash,                 endash ] }; // "-"
    key <AE12> { [             equal,              plus,              notequal,              plusminus ] }; // "="

    // 2nd keyboard row
    key <AD01> { [   Cyrillic_shorti,   Cyrillic_SHORTI,              NoSymbol,             dead_breve  ] }; // "q"
    key <AD02> { [      Cyrillic_tse,      Cyrillic_TSE,              NoSymbol,               NoSymbol  ] }; // "w"
    key <AD03> { [        Cyrillic_u,        Cyrillic_U,              EuroSign,               NoSymbol  ] }; // "e"
    key <AD04> { [       Cyrillic_ka,       Cyrillic_KA,            registered,         dead_abovering  ] }; // "r"
    key <AD05> { [       Cyrillic_ie,       Cyrillic_IE,             trademark,               NoSymbol  ] }; // "t"
    key <AD06> { [       Cyrillic_en,       Cyrillic_EN,                 U0463,                  U0462  ] }; // "y" // U+0463 CYRILLIC SMALL LETTER YAT // U+0462 CYRILLIC CAPITAL LETTER YAT
    key <AD07> { [      Cyrillic_ghe,      Cyrillic_GHE,                 U0475,                  U0474  ] }; // "u" // U+0475 CYRILLIC SMALL LETTER IZHITSA // U+0474 CYRILLIC CAPITAL LETTER IZHITSA
    key <AD08> { [      Cyrillic_sha,      Cyrillic_SHA,           Ukrainian_i,            Ukrainian_I  ] }; // "i"
    key <AD09> { [    Cyrillic_shcha,    Cyrillic_SHCHA,                 U0473,                  U0472  ] }; // "o" // U+0473 CYRILLIC SMALL LETTER FITA // U+0472 CYRILLIC CAPITAL LETTER FITA
    key <AD10> { [       Cyrillic_ze,       Cyrillic_ZE,                 acute,            doubleacute  ] }; // "p"
    key <AD11> { [       Cyrillic_ha,       Cyrillic_HA,           bracketleft,              braceleft  ] }; // "["
    key <AD12> { [ Cyrillic_hardsign, Cyrillic_HARDSIGN,          bracketright,             braceright  ] }; // "]"

    // 3rd keyboard row
    key <AC01> { [       Cyrillic_ef,       Cyrillic_EF,                 U2248,                 U2318  ] }; // "a" // U+2248 ALMOST EQUAL TO // U+2318 PLACE OF INTEREST SIGN
    key <AC02> { [     Cyrillic_yeru,     Cyrillic_YERU,               section,              NoSymbol  ] }; // "s"
    key <AC03> { [       Cyrillic_ve,       Cyrillic_VE,                degree,                 U2300  ] }; // "d" // U+2300 DIAMETER SIGN
    key <AC04> { [        Cyrillic_a,        Cyrillic_A,              sterling,              NoSymbol  ] }; // "f"
    key <AC05> { [       Cyrillic_pe,       Cyrillic_PE,                 U20B4,              NoSymbol  ] }; // "g" // +₴ // U+20b4 UKRAINIAN HRIVNYA
    key <AC06> { [       Cyrillic_er,       Cyrillic_ER,                 U20BD,              NoSymbol  ] }; // "h" // U+20BD RUSSIAN RUBLE
    key <AC07> { [        Cyrillic_o,        Cyrillic_O,    doublelowquotemark,    singlelowquotemark  ] }; // "j" // +S‚
    key <AC08> { [       Cyrillic_el,       Cyrillic_EL,   leftdoublequotemark,   leftsinglequotemark  ] }; // "k"
    key <AC09> { [       Cyrillic_de,       Cyrillic_DE,  rightdoublequotemark,  rightsinglequotemark  ] }; // "l"
    key <AC10> { [      Cyrillic_zhe,      Cyrillic_ZHE,   leftsinglequotemark,        dead_diaeresis  ] }; // ";"
    key <AC11> { [        Cyrillic_e,        Cyrillic_E,  rightsinglequotemark,              NoSymbol  ] }; // "'"
    key <LSGT> { [             slash,         backslash,              NoSymbol,              NoSymbol  ] }; // "\"

    // 4th keyboard row
    key <BKSL> { [             slash,         backslash,              NoSymbol,              NoSymbol  ] };
    key <AB01> { [       Cyrillic_ya,       Cyrillic_YA,              NoSymbol,          dead_cedilla  ] }; // "z"
    key <AB02> { [      Cyrillic_che,      Cyrillic_CHE,              multiply,                 U22C5  ] }; // "x" // U+22C5 DOT OPERATOR (·)
    key <AB03> { [       Cyrillic_es,       Cyrillic_ES,             copyright,                  cent  ] }; // "c"
    key <AB04> { [       Cyrillic_em,       Cyrillic_EM,             downarrow,            dead_caron  ] }; // "v"
    key <AB05> { [        Cyrillic_i,        Cyrillic_I,                 U03B2,                 U03B1  ] }; // "b" // +β +Sα // U+03B2 GREEK SMALL LETTER BETA // U+03B1 GREEK SMALL LETTER ALPHA
    key <AB06> { [       Cyrillic_te,       Cyrillic_TE,              NoSymbol,            dead_tilde  ] }; // "n"
    key <AB07> { [ Cyrillic_softsign, Cyrillic_SOFTSIGN,                 U2212,    enfilledcircbullet  ] }; // "m" // U+2212 MINUS SIGN (−)
    key <AB08> { [       Cyrillic_be,       Cyrillic_BE,         guillemotleft,                  less  ] }; // "," // +S<
    key <AB09> { [       Cyrillic_yu,       Cyrillic_YU,        guillemotright,               greater  ] }; // "." // +S>
    key <AB10> { [            period,             comma,              division,            dead_acute  ] }; // "/" // +÷

    // 5th keyboard row
    key <SPCE> { [             space,             space,          nobreakspace,          nobreakspace  ] }; // " "

    // Adds comma on keypad DELETE key
    include "kpdl(comma)"
};
BIRMAN_RU_EOF
    ok "symbols/ru: добавлен typo-birman-ru"
fi

# Убираем второй `default` у наших блоков (лечим установку старой версией).
python3 - "$SYM_US" "$SYM_RU" <<'PY'
import re, sys

MARKERS = {
    'us': 'typo-birman-en',
    'ru': 'typo-birman-ru',
}
for path, marker in zip(sys.argv[1:], ('typo-birman-en', 'typo-birman-ru')):
    with open(path, encoding='utf-8') as fh:
        lines = fh.readlines()
    changed = False
    for i, line in enumerate(lines):
        if re.match(rf'\s*xkb_symbols\s+"{re.escape(marker)}"\s*\{{', line):
            for j in range(max(0, i - 4), i):
                if 'partial' in lines[j] and re.search(r'\bdefault\b', lines[j]):
                    lines[j] = re.sub(r'\bdefault\s+', '', lines[j])
                    changed = True
            break
    if changed:
        with open(path, 'w', encoding='utf-8') as fh:
            fh.writelines(lines)
PY

# --------------------------------------------------------------------------
# 2. Регистрация вариантов в evdev.xml
# --------------------------------------------------------------------------
echo "== evdev.xml =="

python3 - "$RULES_XML" <<'PY'
import sys, xml.etree.ElementTree as ET

path = sys.argv[1]
tree = ET.parse(path)
root = tree.getroot()

VARIANTS = [
    ('us', 'typo-birman-en', 'English (Typographic by Ilya Birman)'),
    ('ru', 'typo-birman-ru', 'Russian (Typographic by Ilya Birman)'),
]

for layout, name, description in VARIANTS:
    for item in root.findall('./layoutList/layout'):
        ci = item.find('./configItem')
        if ci is None or ci.findtext('./name') != layout:
            continue
        vl = item.find('./variantList')
        if vl is None:
            vl = ET.SubElement(item, 'variantList')
        for other in list(vl.findall('./variant')):
            if other.findtext('./configItem/name') == name:
                vl.remove(other)
        variant = ET.Element('variant')
        vci = ET.SubElement(variant, 'configItem')
        ET.SubElement(vci, 'name').text = name
        ET.SubElement(vci, 'description').text = description
        vl.insert(0, variant)
        print(f"  {layout}: вариант {name} зарегистрирован")
        break
    else:
        print(f"  ВНИМАНИЕ: раскладка {layout} не найдена в evdev.xml")

tree.write(path)
PY

# --------------------------------------------------------------------------
# 3. Регистрация вариантов в evdev.lst (нужно для setxkbmap / gkbd)
# --------------------------------------------------------------------------
echo "== evdev.lst =="

sed -i -E '/^[[:space:]]*typo-birman-(en|ru)[[:space:]]/d' "$RULES_LST"
sed -i -E 's/^(! variant[[:space:]]*)$/\1\n  typo-birman-en         us: English (Typographic by Ilya Birman)\n  typo-birman-ru         ru: Russian (Typographic by Ilya Birman)/' "$RULES_LST"
ok "варианты прописаны в evdev.lst"

# --------------------------------------------------------------------------
# 4. Настройки GNOME — от имени пользователя, а не root
# --------------------------------------------------------------------------
if [ "${SKIP_GSETTINGS:-0}" = "1" ]; then
    echo "== gsettings: пропущено (SKIP_GSETTINGS=1) =="
else
    echo "== Настройки GNOME =="
    TARGET_USER=$(resolve_user) || die "не удалось определить пользователя графической сессии; задайте SUDO_USER"

    UID_TARGET=$(id -u "$TARGET_USER")
    run_as_user() {
        sudo -u "$TARGET_USER" \
            env XDG_RUNTIME_DIR="/run/user/$UID_TARGET" \
                DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$UID_TARGET/bus" \
            gsettings "$@"
    }

    run_as_user set org.gnome.desktop.input-sources xkb-options "['lv3:ralt_switch']"
    run_as_user set org.gnome.desktop.input-sources sources \
        "[('xkb', 'us+typo-birman-en'), ('xkb', 'ru+typo-birman-ru')]"

    ok "AltGr (правый Alt) включён"
    ok "раскладки us+typo-birman-en и ru+typo-birman-ru выбраны ($TARGET_USER)"

    if [ "${BIRMAN_ALT_SHIFT:-0}" = "1" ]; then
        run_as_user set org.gnome.desktop.wm.keybindings switch-input-source "['<Shift>Alt_L']"
        run_as_user set org.gnome.desktop.wm.keybindings switch-input-source-backward "['<Alt>Shift_L']"
        ok "переключение раскладок: Shift+Alt"
    fi
fi

# --------------------------------------------------------------------------
# Итог
# --------------------------------------------------------------------------
echo
printf '%sГотово.%s Остался один шаг — выйдите из сессии и войдите снова.\n' "$C_OK" "$C_OFF"
echo
printf '%sgnome-shell читает список раскладок из evdev.xml только при старте,\n' "$C_WARN"
printf 'поэтому без перезахода новые варианты молча игнорируются.%s\n' "$C_OFF"
echo
echo "Проверка после входа: AltGr+E (англ.) и AltGr+У (рус.) должны давать €."
echo "Полная самопроверка:"
echo "  sudo bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/dissy22/ilya_birman_layouts_for_ubuntu/main/verify.sh)\""
