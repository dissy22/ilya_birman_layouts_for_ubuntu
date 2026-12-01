#!/usr/bin/env bash
#
# Самопроверка установки типографских раскладок Ильи Бирмана.
# Запускать от обычного пользователя, sudo не нужен.
#
#   bash verify.sh
#
# Протестировано на Ubuntu 24.04 LTS (GNOME 46, Wayland).

set -uo pipefail

XKB_ROOT="${XKB_ROOT:-/usr/share/X11/xkb}"
SYM_US="$XKB_ROOT/symbols/us"
SYM_RU="$XKB_ROOT/symbols/ru"
RULES_XML="$XKB_ROOT/rules/evdev.xml"
RULES_LST="$XKB_ROOT/rules/evdev.lst"

if [ -t 1 ]; then
    C_OK=$'\033[32m'; C_ERR=$'\033[31m'; C_WARN=$'\033[33m'; C_OFF=$'\033[0m'
else
    C_OK=; C_ERR=; C_WARN=; C_OFF=
fi
ok()   { printf '  %s[OK]%s %s\n' "$C_OK" "$C_OFF" "$*"; }
bad()  { printf '  %s[FAIL]%s %s\n' "$C_ERR" "$C_OFF" "$*"; FAILED=1; }
warn() { printf '  %s[!!]%s %s\n' "$C_WARN" "$C_OFF" "$*"; }
FAILED=0

echo "=== 1. Файлы раскладок ==="
for pair in "us:typo-birman-en" "ru:typo-birman-ru"; do
    lay=${pair%%:*}; var=${pair##*:}
    if grep -q "xkb_symbols \"$var\"" "$XKB_ROOT/symbols/$lay" 2>/dev/null; then
        ok "symbols/$lay содержит $var"
    else
        bad "symbols/$lay НЕ содержит $var"
    fi
done

echo "=== 2. Регистрация вариантов ==="
for var in typo-birman-en typo-birman-ru; do
    grep -q "$var" "$RULES_XML" 2>/dev/null \
        && ok "evdev.xml: $var" || bad "evdev.xml: нет $var"
    grep -q "$var" "$RULES_LST" 2>/dev/null \
        && ok "evdev.lst: $var" || bad "evdev.lst: нет $var"
done

echo "=== 3. Настройки GNOME ==="
if [ "${SKIP_GSETTINGS:-0}" = "1" ]; then
    warn "пропущено (SKIP_GSETTINGS=1)"
else
    echo "  sources:     $(gsettings get org.gnome.desktop.input-sources sources 2>&1)"
    echo "  xkb-options: $(gsettings get org.gnome.desktop.input-sources xkb-options 2>&1)"

    gsettings get org.gnome.desktop.input-sources sources 2>/dev/null | grep -q "typo-birman-en" \
        && ok "английская раскладка выбрана" || bad "английская раскладка НЕ выбрана"
    gsettings get org.gnome.desktop.input-sources sources 2>/dev/null | grep -q "typo-birman-ru" \
        && ok "русская раскладка выбрана" || bad "русская раскладка НЕ выбрана"
    gsettings get org.gnome.desktop.input-sources xkb-options 2>/dev/null | grep -q "lv3:ralt_switch" \
        && ok "AltGr (правый Alt) включён" || bad "AltGr НЕ включён"
fi

echo "=== 4. Компиляция keymap (libxkbcommon — то же, что использует Wayland) ==="
python3 - "$XKB_ROOT" <<'PY'
import ctypes, os, sys

xkb_root = sys.argv[1]
# XKB_CONFIG_ROOT понимает libxkbcommon; нужен для проверки копии дерева.
os.environ.setdefault('XKB_CONFIG_ROOT', xkb_root)

try:
    lib = ctypes.CDLL('libxkbcommon.so.0')
except OSError:
    print('  libxkbcommon не найдена, шаг пропущен')
    sys.exit(0)

lib.xkb_context_new.restype = ctypes.c_void_p
lib.xkb_context_new.argtypes = [ctypes.c_int]
lib.xkb_keymap_new_from_names.restype = ctypes.c_void_p
lib.xkb_keymap_new_from_names.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_int]
lib.xkb_keymap_get_as_string.restype = ctypes.c_char_p
lib.xkb_keymap_get_as_string.argtypes = [ctypes.c_void_p, ctypes.c_int]


class Names(ctypes.Structure):
    _fields_ = [('rules', ctypes.c_char_p), ('model', ctypes.c_char_p),
                ('layout', ctypes.c_char_p), ('variant', ctypes.c_char_p),
                ('options', ctypes.c_char_p)]


ctx = lib.xkb_context_new(0)
fails = 0

# Компилируем сразу обе группы — ровно так это делает mutter.
cases = [
    ('us+typo-birman-en', b'us', b'typo-birman-en'),
    ('ru+typo-birman-ru', b'ru', b'typo-birman-ru'),
    ('us+ru (обе группы)', b'us,ru', b'typo-birman-en,typo-birman-ru'),
]

for label, layout, variant in cases:
    names = Names(b'evdev', b'pc105+inet', layout, variant, b'lv3:ralt_switch')
    km = lib.xkb_keymap_new_from_names(ctx, ctypes.byref(names), 0)
    if not km:
        print(f'  \033[31m[FAIL]\033[0m {label}: keymap не компилируется')
        fails += 1
        continue
    text = lib.xkb_keymap_get_as_string(km, 1).decode()
    if 'EuroSign' in text and 'dead_tilde' in text:
        print(f'  \033[32m[OK]\033[0m {label}: AltGr-символы на месте (€, dead keys)')
    else:
        print(f'  \033[31m[FAIL]\033[0m {label}: нет AltGr-символов')
        fails += 1

sys.exit(1 if fails else 0)
PY
[ $? -ne 0 ] && FAILED=1

echo "=== 5. Живая сессия ==="
if command -v xkbcomp >/dev/null 2>&1 && [ -n "${DISPLAY:-}" ] && [ -z "${XKB_ROOT_OVERRIDE:-}" ]; then
    if xkbcomp -xkb "$DISPLAY" - 2>/dev/null | grep -q "EuroSign"; then
        ok "AltGr-символы активны в текущей сессии"
    else
        warn "в текущей сессии AltGr-символов нет — нужен выход и повторный вход"
    fi
fi

echo
if [ "$FAILED" -eq 0 ]; then
    printf '%sВсё в порядке.%s\n' "$C_OK" "$C_OFF"
else
    printf '%sЕсть проблемы — см. [FAIL] выше.%s\n' "$C_ERR" "$C_OFF"
    exit 1
fi
