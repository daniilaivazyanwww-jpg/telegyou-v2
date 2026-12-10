#!/bin/bash
# «Кто смотрел профиль» — отдельная фича (клиентская часть).
# Сервер: новые эндпоинты /visit/<id> и /visitors нужно добавить вручную
# в уже работающий Cloudflare Worker telegyou-banners (см. черновик патча
# в репозитории telegyou-server: "telegyou vercel server/visitors-worker-patch.js").
# Пока воркер не обновлён — запросы клиента будут просто получать 404 и
# ничего не сломают (экран покажет «не удалось связаться с сервером»,
# с кнопкой «Обновить»).
python3 - <<'PY'
import sys
sys.path.insert(0, "mod")
from _ascii import install, to_ascii

MSG = "TMessagesProj/src/main/java/org/telegram/messenger/"
UI = "TMessagesProj/src/main/java/org/telegram/ui/"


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
        s = s.replace(old, new)
        changed += 1
    open(path, "w", encoding="utf-8").write(s)
    print("%s: применено правок %d/%d" % (tag, changed, len(replacements)))


# 1) Новые классы
install("TelegyouVisitors.java", MSG)
install("TelegyouVisitorsFragment.java", UI)

# 2) Пункт меню в «Защите» -> экран со списком visitors
patch(UI + "TelegyouSecurityFragment.java", [
    (
        '        list.addView(v);\n'
        '    }\n'
        '}\n',
        '        list.addView(v);\n'
        '\n'
        '        // ---- кто смотрел профиль\n'
        '        list.addView(TelegyouUi.section(c, TelegyouLang.t("\\u041f\\u0440\\u043e\\u0444\\u0438\\u043b\\u044c")));\n'
        '        LinearLayout pv = TelegyouUi.card(c);\n'
        '        pv.addView(TelegyouUi.arrowRow(c, TelegyouLang.t("\\u041a\\u0442\\u043e \\u0441\\u043c\\u043e\\u0442\\u0440\\u0435\\u043b \\u043f\\u0440\\u043e\\u0444\\u0438\\u043b\\u044c"),\n'
        '                null, new TelegyouUi.OnClick() {\n'
        '            @Override\n'
        '            public void run() {\n'
        '                presentFragment(new TelegyouVisitorsFragment());\n'
        '            }\n'
        '        }));\n'
        '        list.addView(pv);\n'
        '    }\n'
        '}\n',
        True,
    ),
], "visitors(security-nav)")

# 3) Логируем просмотр чужого профиля — в той же точке, где уже рисуется
#    баннер в шапке профиля (ProfileActivity уже знает userId там).
patch(UI + "ProfileActivity.java", [
    (
        '                if (userId != 0) { // telegyou:banner\n'
        '                    org.telegram.messenger.TelegyouBannerNet.draw(this, canvas, userId, userId == getUserConfig().getClientUserId(), getMeasuredWidth(), y1, mediaHeaderAnimationProgress);\n'
        '                }\n',
        '                if (userId != 0) { // telegyou:banner\n'
        '                    org.telegram.messenger.TelegyouBannerNet.draw(this, canvas, userId, userId == getUserConfig().getClientUserId(), getMeasuredWidth(), y1, mediaHeaderAnimationProgress);\n'
        '                    org.telegram.messenger.TelegyouVisitors.report(getCurrentAccount(), userId); // telegyou:visitors\n'
        '                }\n',
        True,
    ),
], "visitors(profile-report)")
PY
