#!/bin/bash
# Кладёт Java-классы плагинов и подключает страницу «Плагины».
# Система плагинов - функция exteraGram (exteraSquad), github.com/exteraSquad/exteraGram, GPL-3.0.
python3 - <<'PY'
import os
def to_ascii(s):
    out = []
    for ch in s:
        o = ord(ch)
        if o < 128:
            out.append(ch)
        elif o < 0x10000:
            out.append("\\u%04x" % o)
        else:
            o -= 0x10000
            out.append("\\u%04x\\u%04x" % (0xD800 + (o >> 10), 0xDC00 + (o & 0x3FF)))
    return "".join(out)

M = "TMessagesProj/src/main/java/org/telegram/"
A = "TMessagesProj_App/src/main/java/org/telegram/messenger/"
for src, dst in [("TelegyouPython.java", A), ("TelegyouPlugins.java", M + "messenger/"),
                 ("TelegyouPluginsFragment.java", M + "ui/")]:
    s = open("plugins/java/" + src, encoding="utf-8").read()
    if src == "TelegyouPluginsFragment.java":
        import re
        # перевод (en/uk) через словарь мода: русские строки -> TelegyouLang.t("...")
        s = re.sub(r'(?<![\w.])"((?:[^"\\\n]|\\.)*[\u0400-\u04ff](?:[^"\\\n]|\\.)*)"', r'org.telegram.messenger.TelegyouLang.t("\1")', s)
    open(dst + src, "w", encoding="ascii").write(to_ascii(s))
    print("plugins-java:", dst + src)

# автозапуск плагинов при старте
f = M + "messenger/ApplicationLoader.java"
s = open(f, encoding="utf-8").read()
if "TelegyouPlugins.startAsync" in s:
    print("plugins-java: автозапуск уже есть")
else:
    a = "        IconGuard.ensureAsync(this);\n"
    if s.count(a) != 1:
        a = "        super.onCreate();\n"
    if s.count(a) != 1:
        print("WARNING plugins-java: место автозапуска не найдено")
    else:
        s = s.replace(a, a + "        try { org.telegram.messenger.TelegyouPlugins.startAsync(); } catch (Throwable ignore) { }\n", 1)
        open(f, "w", encoding="utf-8").write(s)
        print("plugins-java: автозапуск добавлен")

# Пункт «Плагины» в общих настройках Telegram НЕ добавляем — он дублирует
# карточку «Плагины» на главном экране мода (settingsmerge.sh), которая уже
# открывает TelegyouPluginsFragment. Раньше дублировался (id 7778), убрано
# по просьбе пользователя.
print("plugins-java: пункт «Плагины» в нативных настройках пропущен (дублирует главный экран)")
PY
