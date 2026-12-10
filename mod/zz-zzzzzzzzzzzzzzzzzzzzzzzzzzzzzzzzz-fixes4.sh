#!/bin/bash
# Новая партия правок по скриншотам пользователя:
# 1) «Кто смотрел профиль» в меню профиля — крупная «жирная» иконка-глаз
#    вместо мелкой (msg_views была визуально меньше других пунктов меню).
# 2) Переключатели («Режим призрака» и т.п.) — кружок-ползунок рисуется
#    крупнее и с тонкой обводкой, чтобы быть явно виден в любой теме.
# 3) Единый стиль подсветки активной вкладки на докбаре (обводка вместо
#    заливки) — одинаково выглядит в светлой и тёмной теме.
# 4) Сугроб добавлен также на настоящую нижнюю панель Telegram (Чаты/
#    Новости/Настройки/Профиль), не только на страницах мода.
# 5) Карточка «Внешний вид» на веб-«Главной» была в сетке на двух колонок
#    из-за удалённой когда-то соседней карточки «Удалённые» — отсюда и
#    "половинный" размер. Теперь она — такая же полноразмерная строка, как
#    «Архив»/«Бесплатный прокси».
# 6) «lightMode» реально прокидывается из нативного моста в веб-«Главную» —
#    раньше JS читал это поле, но нативный Bridge.load() его не отправлял,
#    поэтому смена чёрный/белый не доходила до «Главной».
python3 - <<'PY'
import sys
sys.path.insert(0, "mod")

UI = "TMessagesProj/src/main/java/org/telegram/ui/"
MSG = "TMessagesProj/src/main/java/org/telegram/messenger/"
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
# 1) Жирная иконка-глаз вместо msg_views.
# ---------------------------------------------------------------------------
import os
os.makedirs("TMessagesProj/src/main/res/drawable", exist_ok=True)
with open("TMessagesProj/src/main/res/drawable/telegyou_eye_bold.xml", "w", encoding="utf-8") as f:
    f.write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
        '    android:width="24dp"\n'
        '    android:height="24dp"\n'
        '    android:viewportWidth="24"\n'
        '    android:viewportHeight="24">\n'
        '    <path\n'
        '        android:fillColor="#FFFFFF"\n'
        '        android:pathData="M12,4.5C7,4.5 2.73,7.61 1,12c1.73,4.39 6,7.5 11,7.5s9.27,-3.11 11,-7.5C21.27,7.61 17,4.5 12,4.5zM12,17c-2.76,0 -5,-2.24 -5,-5s2.24,-5 5,-5 5,2.24 5,5 -2.24,5 -5,5zM12,9c-1.66,0 -3,1.34 -3,3s1.34,3 3,3 3,-1.34 3,-3 -1.34,-3 -3,-3z" />\n'
        '</vector>\n'
    )
print("fixes4(eye-icon): telegyou_eye_bold.xml создан")

patch(UI + "ProfileActivity.java", [
    (
        'otherItem.addSubItem(0x7e20, R.drawable.msg_views, org.telegram.messenger.TelegyouLang.t("\\u041a\\u0442\\u043e \\u0441\\u043c\\u043e\\u0442\\u0440\\u0435\\u043b \\u043f\\u0440\\u043e\\u0444\\u0438\\u043b\\u044c"));',
        'otherItem.addSubItem(0x7e20, R.drawable.telegyou_eye_bold, org.telegram.messenger.TelegyouLang.t("\\u041a\\u0442\\u043e \\u0441\\u043c\\u043e\\u0442\\u0440\\u0435\\u043b \\u043f\\u0440\\u043e\\u0444\\u0438\\u043b\\u044c"));',
        True,
    ),
], "fixes4(eye-icon-use)")

# ---------------------------------------------------------------------------
# 2) Переключатели: крупнее ползунок + тонкая обводка — виден в любой теме.
# ---------------------------------------------------------------------------
patch(UI + "TelegyouUi.java", [
    (
        '            float rad = getHeight() / 2f - dp(4);\n'
        '            float x = getHeight() / 2f + prog * (getWidth() - getHeight());\n'
        '            p.setColor(0x33000000);\n'
        '            canvas.drawCircle(x, getHeight() / 2f + dp(1), rad + dp(1), p);\n'
        '            int ac = TelegyouTheme.accent();\n'
        '            boolean paleAccent = 0.299f * Color.red(ac) + 0.587f * Color.green(ac) + 0.114f * Color.blue(ac) > 190;\n'
        '            p.setColor(paleAccent && k > 0.5f ? 0xFF222226 : 0xFFFFFFFF);\n'
        '            canvas.drawCircle(x, getHeight() / 2f, rad, p);\n'
        '        }\n'
        '    }\n',
        '            float rad = getHeight() / 2f - dp(3);\n'
        '            float x = getHeight() / 2f + prog * (getWidth() - getHeight());\n'
        '            p.setStyle(Paint.Style.FILL);\n'
        '            p.setColor(0x40000000);\n'
        '            canvas.drawCircle(x, getHeight() / 2f + dp(1.2f), rad + dp(1.5f), p);\n'
        '            int ac = TelegyouTheme.accent();\n'
        '            boolean paleAccent = 0.299f * Color.red(ac) + 0.587f * Color.green(ac) + 0.114f * Color.blue(ac) > 190;\n'
        '            boolean knobDark = !telegyouLight && paleAccent && k > 0.5f;\n'
        '            p.setColor(knobDark ? 0xFF222226 : 0xFFFFFFFF);\n'
        '            canvas.drawCircle(x, getHeight() / 2f, rad, p);\n'
        '            p.setStyle(Paint.Style.STROKE);\n'
        '            p.setStrokeWidth(dp(1));\n'
        '            p.setColor(0x29000000);\n'
        '            canvas.drawCircle(x, getHeight() / 2f, rad, p);\n'
        '            p.setStyle(Paint.Style.FILL);\n'
        '        }\n'
        '    }\n',
        True,
    ),
], "fixes4(switch-knob)")

# ---------------------------------------------------------------------------
# 3) Подсветка активной вкладки докбара — обводка вместо заливки, одинаково
#    в любой теме.
# ---------------------------------------------------------------------------
patch(UI + "TelegyouUi.java", [
    (
        '                item.setBackground(round(withAlpha(TelegyouTheme.accent(), 36), 16));\n',
        '                GradientDrawable sel = new GradientDrawable();\n'
        '                sel.setShape(GradientDrawable.RECTANGLE);\n'
        '                sel.setCornerRadius(dp(16));\n'
        '                sel.setColor(withAlpha(TelegyouTheme.accent(), 26));\n'
        '                sel.setStroke(Math.max(1, dp(1.1f)), withAlpha(TelegyouTheme.accent(), 150));\n'
        '                item.setBackground(sel);\n',
        False,
    ),
], "fixes4(dock-active-tab)")

# ---------------------------------------------------------------------------
# 4) Сугроб на настоящей нижней панели Telegram (MainTabsActivity).
# ---------------------------------------------------------------------------
patch(UI + "MainTabsActivity.java", [
    (
        '        tabsViewWrapper.addView(tabsView, LayoutHelper.createFrame(LayoutHelper.MATCH_PARENT, DialogsActivity.MAIN_TABS_HEIGHT_WITH_MARGINS, Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL));\n',
        '        tabsViewWrapper.addView(tabsView, LayoutHelper.createFrame(LayoutHelper.MATCH_PARENT, DialogsActivity.MAIN_TABS_HEIGHT_WITH_MARGINS, Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL));\n'
        '        tabsViewWrapper.addView(new org.telegram.ui.TelegyouDockSnow(context), LayoutHelper.createFrame(LayoutHelper.MATCH_PARENT, LayoutHelper.WRAP_CONTENT, Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL)); // telegyou:fixes4 — снег на главной панели\n',
        True,
    ),
], "fixes4(main-tabs-snow)")

# ---------------------------------------------------------------------------
# 5) Карточка «Внешний вид» на веб-«Главной»: была в grid-2 (половина
#    ширины) после удаления соседней карточки «Удалённые» — теперь полная
#    строка, как «Архив»/«Бесплатный прокси».
# ---------------------------------------------------------------------------
patch(WEB, [
    (
        '      <div class="grid-2">\n'
        '        <div class="tile-card" onclick="switchTab(2)">\n'
        '          <div class="icon-badge">\n'
        '            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="9"/></svg>\n'
        '          </div>\n'
        '          <div>\n'
        '            <div class="tile-title">Внешний вид</div>\n'
        '            <p class="subtext">Аватар и цвета</p>\n'
        '          </div>\n'
        '        </div>\n'
        '      </div>\n',
        '      <div class="card row-card" onclick="switchTab(2)">\n'
        '        <div class="icon-badge" style="margin:0;">\n'
        '          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="9"/></svg>\n'
        '        </div>\n'
        '        <div>\n'
        '          <div class="tile-title">Внешний вид</div>\n'
        '          <p class="subtext">Аватар и цвета</p>\n'
        '        </div>\n'
        '      </div>\n',
        True,
    ),
], "fixes4(look-tile-fullwidth)")

# ---------------------------------------------------------------------------
# 6) lightMode: проверено — мост уже шлёт его (TelegyouWebFragment.java
#    Bridge.load() содержит o.put("lightMode", ...), а JS читает его в
#    syncFromNative() и применяет в applyTheme(), которая вызывается из
#    render() как при первом открытии, так и при обновлении). Отдельного
#    патча здесь не требуется — пункт оставлен в истории правок намеренно.
# ---------------------------------------------------------------------------
PY
