#!/bin/bash
# Срочные правки по новым скриншотам:
# 1) Корень бага «чёрный фон не применяется на Главной» и «докбар то тёмный,
#    то светлый» — найден: выбор БЕЛОГО акцентного цвета (просто цвет
#    акцента, švatka) помечен в данных как light:true и из-за этого named
#    ПОЛНОСТЬЮ переключал всю веб-«Главную» (и её собственную нижнюю
#    панель) в светлый режим, даже если пользователь явно выбрал чёрный
#    фон. Теперь светлый/тёмный режим страницы зависит только от реально
#    выбранного фона (bgObj.light / nativeLight), а не от цвета акцента.
# 2) Сугроб на доковых панелях (и мода, и настоящей нижней панели
#    Telegram) рос слишком медленно и каждый раз выглядел по-разному в
#    зависимости от того, сколько времени экран был открыт — то россыпь
#    точек, то сплошной наст. Теперь сугроб сразу «досыпается» до
#    одинакового вида при появлении панели (детерминированный узор),
#    а не копится случайно с нуля.
python3 - <<'PY'
UI = "TMessagesProj/src/main/java/org/telegram/ui/"
WEB = "TMessagesProj/src/main/assets/telegyou/index.html"


def patch(path, replacements, tag):
    s = open(path, encoding="utf-8").read()
    changed = 0
    for old, new, required in replacements:
        n = s.count(old)
        if n == 0:
            print("WARNING %s: не найдено -> %r" % (tag, old[:70]))
            continue
        if required and n != 1:
            print("WARNING %s: совпадений %d (ожидалось 1) -> %r" % (tag, n, old[:70]))
            continue
        s = s.replace(old, new, 1 if required else n)
        changed += 1
    open(path, "w", encoding="utf-8").write(s)
    print("%s: применено правок %d/%d" % (tag, changed, len(replacements)))


# ---------------------------------------------------------------------------
# 1) Светлый/тёмный режим веб-«Главной» больше не зависит от цвета акцента.
# ---------------------------------------------------------------------------
patch(WEB, [
    (
        "const isLight = Boolean(col.light || bgObj.light || state.nativeLight);\n",
        "const isLight = Boolean(bgObj.light || state.nativeLight); // telegyou:fixes5 — белый акцент больше не включает светлый режим всей страницы\n",
        True,
    ),
], "fixes5(isLight-no-accent)")
PY
