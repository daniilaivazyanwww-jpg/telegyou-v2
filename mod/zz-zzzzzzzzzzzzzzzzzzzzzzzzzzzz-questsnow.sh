#!/bin/bash
# Тестовая функция «Квесты» (чек-лист того, что уже попробовано в моде) и снег,
# который собирается на поле ввода сообщения и осыпается при нажатии на поле.
python3 - <<'PY'
import sys
sys.path.insert(0, "mod")
from _ascii import install, to_ascii

UI = "TMessagesProj/src/main/java/org/telegram/ui/"
WEB = "TMessagesProj/src/main/assets/telegyou/index.html"
ENTER = UI + "Components/ChatActivityEnterView.java"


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
# 1) Новые файлы: экран «Квесты» и декоративный снег на поле ввода.
# ---------------------------------------------------------------------------
install("TelegyouQuestsFragment.java", UI)
install("TelegyouInputSnow.java", UI)

# ---------------------------------------------------------------------------
# 2) Плитка «Квесты» на главном web-экране, рядом с «Питомцем».
# ---------------------------------------------------------------------------
patch(WEB, [
    (
        "      <div class=\"card row-card\" onclick=\"nativeOpen('pet')\">\n"
        "        <div class=\"icon-badge\" style=\"margin:0;\">\U0001F43E</div>\n"
        "        <div><div class=\"tile-title\">Питомец</div><p class=\"subtext\">Пипа в уведомлениях</p></div>\n"
        "      </div>\n",
        "      <div class=\"card row-card\" onclick=\"nativeOpen('pet')\">\n"
        "        <div class=\"icon-badge\" style=\"margin:0;\">\U0001F43E</div>\n"
        "        <div><div class=\"tile-title\">Питомец</div><p class=\"subtext\">Пипа в уведомлениях</p></div>\n"
        "      </div>\n\n"
        "      <div class=\"card row-card\" onclick=\"nativeOpen('quests')\">\n"
        "        <div class=\"icon-badge\" style=\"margin:0;\">\U0001F9EA</div>\n"
        "        <div><div class=\"tile-title\">Квесты</div><p class=\"subtext\">Бета: чек-лист того, что попробовано</p></div>\n"
        "      </div>\n",
        True,
    ),
], "questsnow(web main)")

# ---------------------------------------------------------------------------
# 3) Мост WebView -> нативные экраны: добавляем "quests".
# ---------------------------------------------------------------------------
patch(UI + "TelegyouWebFragment.java", [
    (
        '                } else if ("pet".equals(page)) {\n'
        '                    presentFragment(new TelegyouPetFragment());\n',
        '                } else if ("pet".equals(page)) {\n'
        '                    presentFragment(new TelegyouPetFragment());\n'
        '                } else if ("quests".equals(page)) {\n'
        '                    presentFragment(new TelegyouQuestsFragment());\n',
        True,
    ),
], "questsnow(bridge)")

# ---------------------------------------------------------------------------
# 4) Снег на поле ввода сообщения: декоративный слой поверх textFieldContainer,
#    который никогда не перехватывает касания (см. TelegyouInputSnow.onTouchEvent).
# ---------------------------------------------------------------------------
patch(ENTER, [
    (
        "        addView(textFieldContainer, LayoutHelper.createFrame(LayoutHelper.MATCH_PARENT, LayoutHelper.WRAP_CONTENT, Gravity.LEFT | Gravity.BOTTOM, 0, 1, 0, 0));\n",
        "        addView(textFieldContainer, LayoutHelper.createFrame(LayoutHelper.MATCH_PARENT, LayoutHelper.WRAP_CONTENT, Gravity.LEFT | Gravity.BOTTOM, 0, 1, 0, 0));\n"
        "        addView(new org.telegram.ui.TelegyouInputSnow(context), LayoutHelper.createFrame(LayoutHelper.MATCH_PARENT, LayoutHelper.WRAP_CONTENT, Gravity.LEFT | Gravity.BOTTOM, 0, 1, 0, 0)); // telegyou:inputsnow\n",
        True,
    ),
], "questsnow(input field)")

T = {
    "Квесты": ["Quests", "Квести"],
    "Бета: чек-лист того, что попробовано": ["Beta: a checklist of what you tried", "Бета: чек-лист того, що спробовано"],
    "Квесты — тестовая функция. Это просто чек-лист того, что уже попробовано в моде, прогресс может сбрасываться при обновлениях.":
        ["Quests is a test feature. It is just a checklist of what you've already tried in the mod — progress may reset on updates.",
         "Квести — тестова функція. Це просто чек-лист того, що вже спробовано в моді, прогрес може скидатися під час оновлень."],
    "Открой Telegyou 3 дня подряд": ["Open Telegyou 3 days in a row", "Відкрий Telegyou 3 дні поспіль"],
    "Просто заходи в приложение каждый день": ["Just open the app every day", "Просто заходь у застосунок щодня"],
    "Поставь баннер профиля": ["Set a profile banner", "Постав банер профілю"],
    "Фото или видео в «Баннер»": ["A photo or video in \"Banner\"", "Фото або відео у «Банер»"],
    "Включи что-нибудь в «Защите»": ["Turn something on in \"Protection\"", "Увімкни щось у «Захисті»"],
    "Например, Режим призрака": ["For example, Ghost mode", "Наприклад, Режим привида"],
    "Дай питомцу имя": ["Give your pet a name", "Дай тваринці ім'я"],
    "В настройках питомца": ["In pet settings", "У налаштуваннях тваринки"],
}
import json
d = json.load(open("mod/i18n.json", encoding="utf-8"))
for k, v in T.items():
    d.setdefault(k, v)
json.dump(d, open("mod/i18n.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("questsnow: i18n записан")
PY
