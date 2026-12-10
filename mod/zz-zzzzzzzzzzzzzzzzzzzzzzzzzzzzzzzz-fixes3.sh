#!/bin/bash
# Правки по новой партии скриншотов:
# - карточка «Чат Telegyou» на веб-«Главной» (ссылка на закреплённый чат).
# - пункт «Кто смотрел профиль» также в меню своего профиля (три точки),
#   не только в «Защите».
python3 - <<'PY'
import sys
sys.path.insert(0, "mod")
from _ascii import to_ascii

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


# 1) Веб-«Главная»: карточка «Чат Telegyou» рядом с TikTok
patch(WEB, [
    (
        '        <a class="go-btn" href="#" onclick="nativeOpen(\'tiktok\');return false;">Перейти</a>\n'
        '      </div>\n',
        '        <a class="go-btn" href="#" onclick="nativeOpen(\'tiktok\');return false;">Перейти</a>\n'
        '      </div>\n\n'
        '      <div class="card channel-card">\n'
        '        <div style="display:flex;align-items:center;gap:12px;min-width:0;">\n'
        '          <div class="icon-badge" style="margin:0;">\U0001F4AC</div>\n'
        '          <div style="min-width:0;">\n'
        '            <div class="tile-title" style="font-size:15px;">Чат Telegyou</div>\n'
        '          </div>\n'
        '        </div>\n'
        '        <a class="go-btn" href="#" onclick="nativeOpen(\'telegyouchat\');return false;">Перейти</a>\n'
        '      </div>\n',
        True,
    ),
], "fixes3(web-chat-card)")

# 2) Мост: открытие чата Telegyou
patch(UI + "TelegyouWebFragment.java", [
    (
        '                } else if ("tiktok".equals(page)) {\n'
        '                    Browser.openUrl(getParentActivity(), "https://www.tiktok.com/@telegyoumod.official");\n'
        '                }\n',
        '                } else if ("tiktok".equals(page)) {\n'
        '                    Browser.openUrl(getParentActivity(), "https://www.tiktok.com/@telegyoumod.official");\n'
        '                } else if ("telegyouchat".equals(page)) {\n'
        '                    Browser.openUrl(getParentActivity(), "https://t.me/c/4423659067/1");\n'
        '                }\n',
        True,
    ),
], "fixes3(chat-bridge)")

# 3) Меню своего профиля (три точки): пункт «Кто смотрел профиль», рядом
#    с уже существующим «Баннер профиля».
patch(UI + "ProfileActivity.java", [
    (
        '                otherItem.addSubItem(0x7e1f, R.drawable.msg_addphoto, org.telegram.messenger.TelegyouLang.t("\\u0411\\u0430\\u043d\\u043d\\u0435\\u0440 \\u043f\\u0440\\u043e\\u0444\\u0438\\u043b\\u044f"));',
        '                otherItem.addSubItem(0x7e1f, R.drawable.msg_addphoto, org.telegram.messenger.TelegyouLang.t("\\u0411\\u0430\\u043d\\u043d\\u0435\\u0440 \\u043f\\u0440\\u043e\\u0444\\u0438\\u043b\\u044f"));\n'
        '                otherItem.addSubItem(0x7e20, R.drawable.msg_views, org.telegram.messenger.TelegyouLang.t("\\u041a\\u0442\\u043e \\u0441\\u043c\\u043e\\u0442\\u0440\\u0435\\u043b \\u043f\\u0440\\u043e\\u0444\\u0438\\u043b\\u044c"));',
        True,
    ),
    (
        '                } else if (id == 0x7e1f) {\n'
        '                    presentFragment(new TelegyouBannerFragment());\n'
        '                } else if (id == 0x7e1e) {',
        '                } else if (id == 0x7e1f) {\n'
        '                    presentFragment(new TelegyouBannerFragment());\n'
        '                } else if (id == 0x7e20) {\n'
        '                    presentFragment(new TelegyouVisitorsFragment());\n'
        '                } else if (id == 0x7e1e) {',
        True,
    ),
], "fixes3(profile-menu-visitors)")
PY
