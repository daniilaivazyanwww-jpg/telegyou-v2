#!/bin/bash
# Нижняя панель на нативных экранах (Защита/Внешний вид/Архив), таб «Удалённые» в
# доке становится «Защита», центровка подписи иконки, фикс чёрных тумблеров
# в светлой теме, фикс цвета пометок в «Вид удалённых», сдвиг «Иконка приложения»
# повыше, карточка перехода в TikTok.
python3 - <<'PY'
import sys
sys.path.insert(0, "mod")
from _ascii import to_ascii

MSG = "TMessagesProj/src/main/java/org/telegram/messenger/"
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
# 1) TelegyouPage: поддержка нижней панели (dockIndex() >= 0 — показать докбар).
# ---------------------------------------------------------------------------
patch(UI + "TelegyouPage.java", [
    (
        "    protected abstract void build(Context c, LinearLayout list);\n",
        "    protected abstract void build(Context c, LinearLayout list);\n\n"
        "    /** -1 (по умолчанию) — без нижней панели; иначе 0..3 — активная вкладка. */\n"
        "    protected int dockIndex() {\n"
        "        return -1;\n"
        "    }\n",
        True,
    ),
    (
        "        rebuild();\n"
        "        return root;\n"
        "    }\n",
        "        if (dockIndex() >= 0) {\n"
        "            root.addView(TelegyouUi.dockBar(context, this, dockIndex()),\n"
        "                    new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.BOTTOM));\n"
        "        }\n\n"
        "        rebuild();\n"
        "        return root;\n"
        "    }\n",
        True,
    ),
    (
        "        list.setPadding(0, top, 0, TelegyouUi.dp(56));\n",
        "        list.setPadding(0, top, 0, TelegyouUi.dp(dockIndex() >= 0 ? 112 : 56));\n",
        True,
    ),
], "screens(page dock)")

# ---------------------------------------------------------------------------
# 2) TelegyouUi: сам докбар + фикс тумблера (чёрный, когда включён, в светлой
#    теме; серый, а не вечно-тёмный, когда выключен).
# ---------------------------------------------------------------------------
patch(UI + "TelegyouUi.java", [
    (
        "    public static TextView note(Context c, String s) {\n"
        "        TextView t = text(c, s, 13.5f, 0x80FFFFFF, false);\n"
        "        t.setLineSpacing(0, 1.12f);\n"
        "        LinearLayout.LayoutParams p = matchWrap();\n"
        "        p.leftMargin = dp(24);\n"
        "        p.rightMargin = dp(24);\n"
        "        p.topMargin = dp(10);\n"
        "        t.setLayoutParams(p);\n"
        "        return t;\n"
        "    }\n",
        "    public static TextView note(Context c, String s) {\n"
        "        TextView t = text(c, s, 13.5f, 0x80FFFFFF, false);\n"
        "        t.setLineSpacing(0, 1.12f);\n"
        "        LinearLayout.LayoutParams p = matchWrap();\n"
        "        p.leftMargin = dp(24);\n"
        "        p.rightMargin = dp(24);\n"
        "        p.topMargin = dp(10);\n"
        "        t.setLayoutParams(p);\n"
        "        return t;\n"
        "    }\n\n"
        "    /** Нижняя панель: Главная / Защита / Внешний вид / Архив. */\n"
        "    public static View dockBar(final Context c, final org.telegram.ui.ActionBar.BaseFragment frag, final int active) {\n"
        "        LinearLayout bar = new LinearLayout(c);\n"
        "        bar.setOrientation(LinearLayout.HORIZONTAL);\n"
        "        bar.setBackground(glass(28));\n"
        "        bar.setPadding(dp(10), dp(10), dp(10), dp(10));\n"
        "        final String[] icon = {\"\\uD83C\\uDFE0\", \"\\uD83D\\uDEE1\", \"\\uD83C\\uDFA8\", \"\\uD83D\\uDDC4\"};\n"
        "        final String[] labelKey = {\"Главная\", \"Защита\", \"Внешний вид\", \"Архив\"};\n"
        "        for (int i = 0; i < 4; i++) {\n"
        "            final int idx = i;\n"
        "            LinearLayout item = new LinearLayout(c);\n"
        "            item.setOrientation(LinearLayout.VERTICAL);\n"
        "            item.setGravity(Gravity.CENTER);\n"
        "            item.setPadding(dp(4), dp(7), dp(4), dp(7));\n"
        "            if (idx == active) {\n"
        "                item.setBackground(round(withAlpha(TelegyouTheme.accent(), 36), 16));\n"
        "            }\n"
        "            TextView ic = text(c, icon[idx], 17, Color.WHITE, false);\n"
        "            ic.setGravity(Gravity.CENTER);\n"
        "            item.addView(ic);\n"
        "            TextView lb = text(c, org.telegram.messenger.TelegyouLang.t(labelKey[idx]), 11,\n"
        "                    idx == active ? TelegyouTheme.accent() : fg(0x99FFFFFF), idx == active);\n"
        "            lb.setGravity(Gravity.CENTER);\n"
        "            LinearLayout.LayoutParams llp = matchWrap();\n"
        "            llp.topMargin = dp(3);\n"
        "            item.addView(lb, llp);\n"
        "            item.setOnClickListener(new View.OnClickListener() {\n"
        "                @Override\n"
        "                public void onClick(View v) {\n"
        "                    if (idx == active) {\n"
        "                        return;\n"
        "                    }\n"
        "                    tick(v);\n"
        "                    if (idx == 0) {\n"
        "                        frag.finishFragment();\n"
        "                    } else if (idx == 1) {\n"
        "                        frag.presentFragment(new org.telegram.ui.TelegyouSecurityFragment(), true);\n"
        "                    } else if (idx == 2) {\n"
        "                        frag.presentFragment(new org.telegram.ui.TelegyouLookFragment(), true);\n"
        "                    } else {\n"
        "                        frag.presentFragment(new org.telegram.ui.TelegyouArchiveFragment(), true);\n"
        "                    }\n"
        "                }\n"
        "            });\n"
        "            bar.addView(item, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));\n"
        "        }\n"
        "        return bar;\n"
        "    }\n",
        True,
    ),
    (
        "        protected void onDraw(Canvas canvas) {\n"
        "            float k = Math.max(0f, Math.min(1f, prog));\n"
        "            r.set(0, 0, getWidth(), getHeight());\n"
        "            p.setStyle(Paint.Style.FILL);\n"
        "            p.setColor(mix(0x40FFFFFF, TelegyouTheme.accent(), k) | 0xFF000000);\n"
        "            if (k < 1f) {\n"
        "                p.setColor(mix(0xFF3A3A40, TelegyouTheme.accent(), k));\n"
        "            }\n"
        "            canvas.drawRoundRect(r, getHeight() / 2f, getHeight() / 2f, p);\n",
        "        protected void onDraw(Canvas canvas) {\n"
        "            float k = Math.max(0f, Math.min(1f, prog));\n"
        "            r.set(0, 0, getWidth(), getHeight());\n"
        "            p.setStyle(Paint.Style.FILL);\n"
        "            boolean telegyouLight = TelegyouTheme.lightMode();\n"
        "            int telegyouOff = telegyouLight ? 0x33000000 : 0xFF3A3A40;\n"
        "            int telegyouOn = telegyouLight ? 0xFF1C1C1E : (mix(0x40FFFFFF, TelegyouTheme.accent(), 1f) | 0xFF000000);\n"
        "            p.setColor(mix(telegyouOff, telegyouOn, k));\n"
        "            canvas.drawRoundRect(r, getHeight() / 2f, getHeight() / 2f, p);\n",
        True,
    ),
], "screens(dock+switch)")

# ---------------------------------------------------------------------------
# 3) TelegyouLookFragment: докбар (вкладка 2), «Иконка приложения» чуть выше.
# ---------------------------------------------------------------------------
patch(UI + "TelegyouLookFragment.java", [
    (
        "    private void apply() {\n",
        "    @Override\n"
        "    protected int dockIndex() {\n"
        "        return 2;\n"
        "    }\n\n"
        "    private void apply() {\n",
        True,
    ),
    (
        "        LinearLayout iconCard = TelegyouUi.card(c);\n",
        "        if (list.getChildCount() > 0 && list.getChildAt(list.getChildCount() - 1).getLayoutParams() instanceof LinearLayout.LayoutParams) {\n"
        "            // telegyou:screens — заголовок \"Иконка приложения\" чуть выше\n"
        "            ((LinearLayout.LayoutParams) list.getChildAt(list.getChildCount() - 1).getLayoutParams()).topMargin = TelegyouUi.dp(8);\n"
        "        }\n"
        "        LinearLayout iconCard = TelegyouUi.card(c);\n",
        True,
    ),
], "screens(look dock+nudge)")

# ---------------------------------------------------------------------------
# 4) TelegyouIconFragment: имя иконки и статус по центру (не прижаты влево
#    из-за match_parent ширины внутри вертикального LinearLayout).
# ---------------------------------------------------------------------------
patch(UI + "TelegyouIconFragment.java", [
    (
        "        bigName = TelegyouUi.text(c, \"\", 26, Color.WHITE, true);\n"
        "        bigName.setPadding(0, TelegyouUi.dp(18), 0, 0);\n",
        "        bigName = TelegyouUi.text(c, \"\", 26, Color.WHITE, true);\n"
        "        bigName.setGravity(Gravity.CENTER);\n"
        "        bigName.setPadding(0, TelegyouUi.dp(18), 0, 0);\n",
        True,
    ),
    (
        "        bigState = TelegyouUi.text(c, \"\", 14, 0xE6FFFFFF, true);\n"
        "        bigState.setPadding(TelegyouUi.dp(12), TelegyouUi.dp(4), TelegyouUi.dp(12), TelegyouUi.dp(5));\n",
        "        bigState = TelegyouUi.text(c, \"\", 14, 0xE6FFFFFF, true);\n"
        "        bigState.setGravity(Gravity.CENTER);\n"
        "        bigState.setPadding(TelegyouUi.dp(12), TelegyouUi.dp(4), TelegyouUi.dp(12), TelegyouUi.dp(5));\n",
        True,
    ),
], "screens(icon center)")

# ---------------------------------------------------------------------------
# 5) TelegyouMarksFragment («Вид удалённых»): пометки без выбора красились
#    чистым Color.WHITE в обход fg(), поэтому были не видны на светлом фоне.
# ---------------------------------------------------------------------------
patch(UI + "TelegyouMarksFragment.java", [
    (
        "                t.setBackground(TelegyouUi.round(0x1AFFFFFF, 20));\n"
        "                t.setTextColor(Color.WHITE);\n",
        "                t.setBackground(TelegyouUi.round(0x1AFFFFFF, 20));\n"
        "                t.setTextColor(TelegyouUi.fg(Color.WHITE));\n",
        True,
    ),
], "screens(marks fg)")

# ---------------------------------------------------------------------------
# 6) TelegyouProxyFragment: та же старая реализация add() не сохраняла левый/
#    правый отступ у карточек — переиспользуем TelegyouKit.add().
# ---------------------------------------------------------------------------
patch(UI + "TelegyouProxyFragment.java", [
    (
        "    private void add(LinearLayout list, View v, int topDp) {\n"
        "        LinearLayout.LayoutParams p = TelegyouUi.matchWrap();\n"
        "        p.topMargin = TelegyouUi.dp(topDp);\n"
        "        list.addView(v, p);\n"
        "    }\n",
        "    private void add(LinearLayout list, View v, int topDp) {\n"
        "        TelegyouKit.add(list, v, topDp);\n"
        "    }\n",
        True,
    ),
], "screens(proxy add)")

# ---------------------------------------------------------------------------
# 7) Веб-экран: вкладка дока «Удалённые» (idx 1) теперь тоже сразу открывает
#    единый нативный экран «Защита» (мост "security" уже существует), подпись
#    и иконка дока переименованы.
# ---------------------------------------------------------------------------
patch(WEB, [
    (
        "  if (idx === 3) { nativeOpen('archive'); return; }\n",
        "  if (idx === 3) { nativeOpen('archive'); return; }\n"
        "  if (idx === 1) { nativeOpen('security'); return; }\n",
        True,
    ),
    (
        '      <button class="nav-btn" data-tab="1" onclick="switchTab(1)">\n'
        '        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="3 6 5 6 21 6"/><path d="M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6"/><path d="M10 11v6M14 11v6"/></svg>\n'
        '        <span>Удалённые</span>\n'
        '      </button>\n',
        '      <button class="nav-btn" data-tab="1" onclick="switchTab(1)">\n'
        '        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M12 3l7 3v5c0 5-3 8.5-7 10-4-1.5-7-5-7-10V6l7-3z"/></svg>\n'
        '        <span>Защита</span>\n'
        '      </button>\n',
        True,
    ),
    (
        '        <a class="go-btn" href="#" onclick="nativeOpen(\'channel\');return false;">Перейти</a>\n'
        '      </div>\n',
        '        <a class="go-btn" href="#" onclick="nativeOpen(\'channel\');return false;">Перейти</a>\n'
        '      </div>\n\n'
        '      <div class="card channel-card">\n'
        '        <div style="display:flex;align-items:center;gap:12px;min-width:0;">\n'
        '          <div class="icon-badge" style="margin:0;">\U0001F3B5</div>\n'
        '          <div style="min-width:0;">\n'
        '            <div class="tile-title" style="font-size:15px;">TikTok</div>\n'
        '            <p class="subtext" style="font-size:12px;">@telegyoumod.official</p>\n'
        '          </div>\n'
        '        </div>\n'
        '        <a class="go-btn" href="#" onclick="nativeOpen(\'tiktok\');return false;">Перейти</a>\n'
        '      </div>\n',
        True,
    ),
], "screens(web dock+tiktok)")

# ---------------------------------------------------------------------------
# 8) Мост: открытие TikTok (как и «channel», через Browser.openUrl — тот же
#    надёжный способ, которым уже открывается канал Telegyou).
# ---------------------------------------------------------------------------
patch(UI + "TelegyouWebFragment.java", [
    (
        '                } else if ("channel".equals(page)) {\n'
        '                    Browser.openUrl(getParentActivity(), "https://t.me/telegyoumod");\n'
        '                }\n',
        '                } else if ("channel".equals(page)) {\n'
        '                    Browser.openUrl(getParentActivity(), "https://t.me/telegyoumod");\n'
        '                } else if ("tiktok".equals(page)) {\n'
        '                    Browser.openUrl(getParentActivity(), "https://www.tiktok.com/@telegyoumod.official");\n'
        '                }\n',
        True,
    ),
], "screens(tiktok bridge)")

# ---------------------------------------------------------------------------
# 9) Белый текст/иконки поверх стеклянных/белых карточек — в светлой теме
#    стекло становится сплошным белым (см. unify.sh), поэтому белый текст и
#    белые иконки поверх него пропадают. TelegyouUi.Icon правится в одном
#    месте — fg() сам не трогает насыщенные акцентные цвета, только
#    белый/серый, поэтому это безопасно для ВСЕХ иконок сразу (в т.ч. стрелка
#    «назад», которая есть на каждом экране мода).
# ---------------------------------------------------------------------------
patch(UI + "TelegyouUi.java", [
    (
        "        public Icon(Context c, String data, int color) {\n"
        "            super(c);\n"
        "            setPath(data);\n"
        "            p.setColor(color);\n"
        "        }\n",
        "        public Icon(Context c, String data, int color) {\n"
        "            super(c);\n"
        "            setPath(data);\n"
        "            p.setColor(fg(color));\n"
        "        }\n",
        True,
    ),
    (
        "        public void setTint(int color) {\n"
        "            p.setColor(color);\n"
        "            invalidate();\n"
        "        }\n",
        "        public void setTint(int color) {\n"
        "            p.setColor(fg(color));\n"
        "            invalidate();\n"
        "        }\n",
        True,
    ),
], "screens(icon fg)")

# Экран «Ключ» (TelegyouAdminFragment) — поле ввода ключа.
patch(UI + "TelegyouAdminFragment.java", [
    (
        "            input.setTextColor(Color.WHITE);\n"
        "            input.setHintTextColor(0x66FFFFFF);\n",
        "            input.setTextColor(TelegyouUi.fg(Color.WHITE));\n"
        "            input.setHintTextColor(TelegyouUi.fg(0x66FFFFFF));\n",
        True,
    ),
], "screens(admin fg)")

# Экран «Прокси» — поле вставки ссылки.
patch(UI + "TelegyouProxyFragment.java", [
    (
        "        input.setHintTextColor(0x80FFFFFF);\n"
        "        input.setTextColor(Color.WHITE);\n",
        "        input.setHintTextColor(TelegyouUi.fg(0x80FFFFFF));\n"
        "        input.setTextColor(TelegyouUi.fg(Color.WHITE));\n",
        True,
    ),
], "screens(proxy fg)")

print("screens: готово")
PY
