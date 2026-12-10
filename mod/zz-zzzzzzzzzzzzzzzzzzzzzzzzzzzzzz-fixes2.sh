#!/bin/bash
# Правки по новой партии скриншотов пользователя:
# 1/2) нижняя панель (dockBar) на всех нативных страницах — плоские чёрно-белые
#      значки вместо эмодзи, как на веб-«Главной»; на панели собирается снег
#      (15/16), осыпается при касании, нет снега — если он выключен.
# 3)   настоящий логотип TikTok вместо нотной эмодзи-иконки.
# 5)   текст в превью «Вид удалённых» был белым, но fg() в светлой теме красил
#      его в тёмный на тёмном фоне пузыря — текст становится невидимым; фикс —
#      принудительный белый цвет поверх.
# 4/6) переключатели «Падающий снег» и «Гирлянда» добавлены прямо на страницу
#      «Внешний вид» (раньше были только на отдельной веб-странице, которая
#      больше не открывается из дока).
# 7)   «Цвет фона» сведён только к двум пунктам «Чёрный»/«Белый»; выбор белого
#      переключает в светлый режим не только мод, но и веб-«Главную».
# 8)   пояснительный текст на экране «Дизайн» прижимался к левому краю —
#      добавлены боковые отступы.
# 9-13) один и тот же радиус скругления у всех карточек (glass()) — раньше
#       разные экраны передавали разные числа (18..28), из-за чего форма
#       карточек отличалась от экрана к экрану.
# 14)  убрана карточка «Удалённые» с «Главной» (её функции уже есть в «Защита»).
python3 - <<'PY'
import sys
sys.path.insert(0, "mod")
from _ascii import install, to_ascii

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
# 0) Новый файл: снег на нижней панели (тот же приём, что TelegyouInputSnow).
# ---------------------------------------------------------------------------
install("TelegyouDockSnow.java", UI)

# ---------------------------------------------------------------------------
# 1) TelegyouUi: иконки HOME/SHIELD + единый радиус карточек + докбар с плоскими
#    значками (вместо эмодзи) и со снегом поверх.
# ---------------------------------------------------------------------------
patch(UI + "TelegyouUi.java", [
    (
        '    public static final String ARCHIVE = "M20.54,5.23l-1.39,-1.68C18.88,3.21 18.47,3 18,3H6c-0.47,0 -0.88,0.21 -1.16,0.55L3.46,5.23C3.17,5.57 3,6.02 3,6.5V19c0,1.1 0.9,2 2,2h14c1.1,0 2,-0.9 2,-2V6.5c0,-0.48 -0.17,-0.93 -0.46,-1.27zM12,17.5L6.5,12H10v-2h4v2h3.5L12,17.5zM5.12,5l0.81,-1h12l0.94,1H5.12z";\n',
        '    public static final String ARCHIVE = "M20.54,5.23l-1.39,-1.68C18.88,3.21 18.47,3 18,3H6c-0.47,0 -0.88,0.21 -1.16,0.55L3.46,5.23C3.17,5.57 3,6.02 3,6.5V19c0,1.1 0.9,2 2,2h14c1.1,0 2,-0.9 2,-2V6.5c0,-0.48 -0.17,-0.93 -0.46,-1.27zM12,17.5L6.5,12H10v-2h4v2h3.5L12,17.5zM5.12,5l0.81,-1h12l0.94,1H5.12z";\n'
        '    public static final String HOME = "M10,20v-6h4v6h5v-8h3L12,3 2,12h3v8z";\n'
        '    public static final String SHIELD = "M12,1L3,5v6c0,5.55 3.84,10.74 9,12 5.16,-1.26 9,-6.45 9,-12V5l-9,-4z";\n',
        True,
    ),
    (
        '    public static GradientDrawable glass(float radiusDp) {\n'
        '        GradientDrawable g;\n'
        '        if (TelegyouTheme.lightMode()) {\n',
        '    public static GradientDrawable glass(float radiusDp) {\n'
        '        radiusDp = 24f; // telegyou:fixes2 — единая форма у всех карточек\n'
        '        GradientDrawable g;\n'
        '        if (TelegyouTheme.lightMode()) {\n',
        True,
    ),
    (
        '    /** Нижняя панель: Главная / Защита / Внешний вид / Архив. */\n'
        '    public static View dockBar(final Context c, final org.telegram.ui.ActionBar.BaseFragment frag, final int active) {\n'
        '        LinearLayout bar = new LinearLayout(c);\n'
        '        bar.setOrientation(LinearLayout.HORIZONTAL);\n'
        '        bar.setBackground(glass(28));\n'
        '        bar.setPadding(dp(10), dp(10), dp(10), dp(10));\n'
        '        final String[] icon = {"\\uD83C\\uDFE0", "\\uD83D\\uDEE1", "\\uD83C\\uDFA8", "\\uD83D\\uDDC4"};\n'
        '        final String[] labelKey = {"Главная", "Защита", "Внешний вид", "Архив"};\n'
        '        for (int i = 0; i < 4; i++) {\n'
        '            final int idx = i;\n'
        '            LinearLayout item = new LinearLayout(c);\n'
        '            item.setOrientation(LinearLayout.VERTICAL);\n'
        '            item.setGravity(Gravity.CENTER);\n'
        '            item.setPadding(dp(4), dp(7), dp(4), dp(7));\n'
        '            if (idx == active) {\n'
        '                item.setBackground(round(withAlpha(TelegyouTheme.accent(), 36), 16));\n'
        '            }\n'
        '            TextView ic = text(c, icon[idx], 17, Color.WHITE, false);\n'
        '            ic.setGravity(Gravity.CENTER);\n'
        '            item.addView(ic);\n'
        '            TextView lb = text(c, org.telegram.messenger.TelegyouLang.t(labelKey[idx]), 11,\n'
        '                    idx == active ? TelegyouTheme.accent() : fg(0x99FFFFFF), idx == active);\n'
        '            lb.setGravity(Gravity.CENTER);\n'
        '            LinearLayout.LayoutParams llp = matchWrap();\n'
        '            llp.topMargin = dp(3);\n'
        '            item.addView(lb, llp);\n'
        '            item.setOnClickListener(new View.OnClickListener() {\n'
        '                @Override\n'
        '                public void onClick(View v) {\n'
        '                    if (idx == active) {\n'
        '                        return;\n'
        '                    }\n'
        '                    tick(v);\n'
        '                    if (idx == 0) {\n'
        '                        frag.finishFragment();\n'
        '                    } else if (idx == 1) {\n'
        '                        frag.presentFragment(new org.telegram.ui.TelegyouSecurityFragment(), true);\n'
        '                    } else if (idx == 2) {\n'
        '                        frag.presentFragment(new org.telegram.ui.TelegyouLookFragment(), true);\n'
        '                    } else {\n'
        '                        frag.presentFragment(new org.telegram.ui.TelegyouArchiveFragment(), true);\n'
        '                    }\n'
        '                }\n'
        '            });\n'
        '            bar.addView(item, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));\n'
        '        }\n'
        '        return bar;\n'
        '    }\n',
        '    /** Нижняя панель: Главная / Защита / Внешний вид / Архив. */\n'
        '    public static View dockBar(final Context c, final org.telegram.ui.ActionBar.BaseFragment frag, final int active) {\n'
        '        LinearLayout bar = new LinearLayout(c);\n'
        '        bar.setOrientation(LinearLayout.HORIZONTAL);\n'
        '        bar.setBackground(glass(28));\n'
        '        bar.setPadding(dp(10), dp(10), dp(10), dp(10));\n'
        '        final String[] iconPath = {HOME, SHIELD, PALETTE, ARCHIVE};\n'
        '        final String[] labelKey = {"Главная", "Защита", "Внешний вид", "Архив"};\n'
        '        for (int i = 0; i < 4; i++) {\n'
        '            final int idx = i;\n'
        '            LinearLayout item = new LinearLayout(c);\n'
        '            item.setOrientation(LinearLayout.VERTICAL);\n'
        '            item.setGravity(Gravity.CENTER);\n'
        '            item.setPadding(dp(4), dp(7), dp(4), dp(7));\n'
        '            if (idx == active) {\n'
        '                item.setBackground(round(withAlpha(TelegyouTheme.accent(), 36), 16));\n'
        '            }\n'
        '            Icon ic = new Icon(c, iconPath[idx], idx == active ? TelegyouTheme.accent() : fg(0x99FFFFFF));\n'
        '            item.addView(ic, new LinearLayout.LayoutParams(dp(22), dp(22)));\n'
        '            TextView lb = text(c, org.telegram.messenger.TelegyouLang.t(labelKey[idx]), 11,\n'
        '                    idx == active ? TelegyouTheme.accent() : fg(0x99FFFFFF), idx == active);\n'
        '            lb.setGravity(Gravity.CENTER);\n'
        '            LinearLayout.LayoutParams llp = matchWrap();\n'
        '            llp.topMargin = dp(3);\n'
        '            item.addView(lb, llp);\n'
        '            item.setOnClickListener(new View.OnClickListener() {\n'
        '                @Override\n'
        '                public void onClick(View v) {\n'
        '                    if (idx == active) {\n'
        '                        return;\n'
        '                    }\n'
        '                    tick(v);\n'
        '                    if (idx == 0) {\n'
        '                        frag.finishFragment();\n'
        '                    } else if (idx == 1) {\n'
        '                        frag.presentFragment(new org.telegram.ui.TelegyouSecurityFragment(), true);\n'
        '                    } else if (idx == 2) {\n'
        '                        frag.presentFragment(new org.telegram.ui.TelegyouLookFragment(), true);\n'
        '                    } else {\n'
        '                        frag.presentFragment(new org.telegram.ui.TelegyouArchiveFragment(), true);\n'
        '                    }\n'
        '                }\n'
        '            });\n'
        '            bar.addView(item, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));\n'
        '        }\n'
        '        FrameLayout wrap = new FrameLayout(c);\n'
        '        wrap.addView(bar, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));\n'
        '        wrap.addView(new org.telegram.ui.TelegyouDockSnow(c), new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));\n'
        '        return wrap;\n'
        '    }\n',
        True,
    ),
], "fixes2(ui)")

# ---------------------------------------------------------------------------
# 2) TelegyouTheme: «Цвет фона» — только «Чёрный» и «Белый».
# ---------------------------------------------------------------------------
patch(MSG + "TelegyouTheme.java", [
    (
        '    public static final String[] BG_NAMES = {\n'
        '            "\\u0427\\u0451\\u0440\\u043d\\u044b\\u0439", "\\u0413\\u0440\\u0430\\u0444\\u0438\\u0442", "\\u041f\\u043e\\u043b\\u043d\\u043e\\u0447\\u044c", "\\u0411\\u043e\\u0440\\u0434\\u043e", "\\u0425\\u0432\\u043e\\u044f", "\\u0418\\u043d\\u0434\\u0438\\u0433\\u043e", "\\u041e\\u043a\\u0435\\u0430\\u043d", "\\u041c\\u043e\\u043a\\u043a\\u043e", "\\u0421\\u0432\\u0435\\u0442\\u043b\\u044b\\u0439"\n'
        '    };\n'
        '    public static final int[] BGS = {\n'
        '            0xFF000000, 0xFF111113, 0xFF070B1E, 0xFF1A080E, 0xFF06140D, 0xFF0F0828, 0xFF05141C, 0xFF16100C, 0xFFF5F5F7\n'
        '    };\n'
        '    /** telegyou:unify — индекс светлого фона (совпадает с веб-экраном "Светлый"). */\n'
        '    public static final int LIGHT_BG_INDEX = BGS.length - 1;\n',
        '    public static final String[] BG_NAMES = {\n'
        '            "\\u0427\\u0451\\u0440\\u043d\\u044b\\u0439", "\\u0411\\u0435\\u043b\\u044b\\u0439"\n'
        '    };\n'
        '    public static final int[] BGS = {\n'
        '            0xFF000000, 0xFFF5F5F7\n'
        '    };\n'
        '    /** telegyou:fixes2 — индекс светлого фона ("Белый"). */\n'
        '    public static final int LIGHT_BG_INDEX = BGS.length - 1;\n',
        True,
    ),
], "fixes2(theme-bg)")

# ---------------------------------------------------------------------------
# 3) TelegyouMarksFragment: текст превью пузыря всегда белый (пузырь всегда
#    тёмный, независимо от темы — fg() красил белый текст в тёмный и в светлой
#    теме он становился невидимым на тёмном фоне пузыря).
# ---------------------------------------------------------------------------
patch(UI + "TelegyouMarksFragment.java", [
    (
        '        TextView msg = TelegyouUi.text(c, "\\u042d\\u0442\\u043e \\u0441\\u043e\\u043e\\u0431\\u0449\\u0435\\u043d\\u0438\\u0435 \\u0441\\u043e\\u0431\\u0435\\u0441\\u0435\\u0434\\u043d\\u0438\\u043a \\u0443\\u0434\\u0430\\u043b\\u0438\\u043b", 16, Color.WHITE, false);\n'
        '        msg.setLineSpacing(0, 1.12f);\n'
        '        bubble.addView(msg, TelegyouKit.wrap());\n'
        '        bubbleTime = TelegyouUi.text(c, "12:30", 12, 0x99FFFFFF, false);\n',
        '        TextView msg = TelegyouUi.text(c, "\\u042d\\u0442\\u043e \\u0441\\u043e\\u043e\\u0431\\u0449\\u0435\\u043d\\u0438\\u0435 \\u0441\\u043e\\u0431\\u0435\\u0441\\u0435\\u0434\\u043d\\u0438\\u043a \\u0443\\u0434\\u0430\\u043b\\u0438\\u043b", 16, Color.WHITE, false);\n'
        '        msg.setTextColor(Color.WHITE); // telegyou:fixes2 — пузырь всегда тёмный, текст всегда белый\n'
        '        msg.setLineSpacing(0, 1.12f);\n'
        '        bubble.addView(msg, TelegyouKit.wrap());\n'
        '        bubbleTime = TelegyouUi.text(c, "12:30", 12, 0x99FFFFFF, false);\n'
        '        bubbleTime.setTextColor(0x99FFFFFF);\n',
        True,
    ),
], "fixes2(marks-bubble)")

# ---------------------------------------------------------------------------
# 3.5) TelegyouDesignFragment: пояснение прижималось к левому краю — note()
#      сам выставляет leftMargin/rightMargin=24dp, но build() передавал
#      отдельный np (только topMargin) вторым параметром addView(), который
#      эти отступы перебивает. Добавляем те же боковые отступы в np.
# ---------------------------------------------------------------------------
patch(UI + "TelegyouDesignFragment.java", [
    (
        '        LinearLayout.LayoutParams np = TelegyouUi.matchWrap();\n'
        '        np.topMargin = TelegyouUi.dp(14);\n',
        '        LinearLayout.LayoutParams np = TelegyouUi.matchWrap();\n'
        '        np.topMargin = TelegyouUi.dp(14);\n'
        '        np.leftMargin = TelegyouUi.dp(24); // telegyou:fixes2 — не перебивать боковые отступы note()\n'
        '        np.rightMargin = TelegyouUi.dp(24);\n',
        True,
    ),
], "fixes2(design-note-margin)")

# ---------------------------------------------------------------------------
# 4) TelegyouLookFragment: переключатели «Падающий снег» / «Гирлянда» прямо на
#    странице «Внешний вид».
# ---------------------------------------------------------------------------
patch(UI + "TelegyouLookFragment.java", [
    (
        '        list.addView(TelegyouUi.section(c, "\\u0426\\u0432\\u0435\\u0442 \\u0444\\u043e\\u043d\\u0430"));\n'
        '        LinearLayout bgs = TelegyouUi.card(c);\n'
        '        bgs.addView(grid(c, 4, TelegyouTheme.BGS.length, true));\n'
        '        list.addView(bgs);\n',
        '        list.addView(TelegyouUi.section(c, "\\u0426\\u0432\\u0435\\u0442 \\u0444\\u043e\\u043d\\u0430"));\n'
        '        LinearLayout bgs = TelegyouUi.card(c);\n'
        '        bgs.addView(grid(c, 4, TelegyouTheme.BGS.length, true));\n'
        '        list.addView(bgs);\n'
        '\n'
        '        list.addView(TelegyouUi.section(c, "\\u041d\\u043e\\u0432\\u044b\\u0439 \\u0433\\u043e\\u0434"));\n'
        '        LinearLayout newyear = TelegyouUi.card(c);\n'
        '        newyear.addView(new TelegyouUi.SwitchRow(c, "\\u041f\\u0430\\u0434\\u0430\\u044e\\u0449\\u0438\\u0439 \\u0441\\u043d\\u0435\\u0433", "\\u0421\\u043d\\u0435\\u0436\\u0438\\u043d\\u043a\\u0438 \\u043f\\u043e\\u0432\\u0435\\u0440\\u0445 \\u0432\\u0441\\u0435\\u0433\\u043e \\u043f\\u0440\\u0438\\u043b\\u043e\\u0436\\u0435\\u043d\\u0438\\u044f",\n'
        '                org.telegram.ui.TelegyouSnow.isOn(), new TelegyouUi.OnBool() {\n'
        '            @Override\n'
        '            public void on(boolean v) {\n'
        '                org.telegram.ui.TelegyouSnow.setOn(v);\n'
        '            }\n'
        '        }));\n'
        '        newyear.addView(TelegyouUi.divider(c));\n'
        '        newyear.addView(new TelegyouUi.SwitchRow(c, "\\u0413\\u0438\\u0440\\u043b\\u044f\\u043d\\u0434\\u0430", "\\u041d\\u043e\\u0432\\u043e\\u0433\\u043e\\u0434\\u043d\\u0438\\u0435 \\u043e\\u0433\\u043e\\u043d\\u044c\\u043a\\u0438 \\u043f\\u043e\\u0432\\u0435\\u0440\\u0445 \\u043f\\u0440\\u0438\\u043b\\u043e\\u0436\\u0435\\u043d\\u0438\\u044f",\n'
        '                org.telegram.ui.TelegyouGarland.isOn(), new TelegyouUi.OnBool() {\n'
        '            @Override\n'
        '            public void on(boolean v) {\n'
        '                org.telegram.ui.TelegyouGarland.setOn(v);\n'
        '            }\n'
        '        }));\n'
        '        list.addView(newyear);\n',
        True,
    ),
], "fixes2(look-newyear)")

# ---------------------------------------------------------------------------
# 5) TelegyouWebFragment: мост сообщает JS, включена ли сейчас светлая тема,
#    чтобы «Главная» (веб-экран) тоже перекрашивалась вслед за «Цвет фона».
# ---------------------------------------------------------------------------
patch(UI + "TelegyouWebFragment.java", [
    (
        '                o.put("bg", TelegyouTheme.bgIndex());\n',
        '                o.put("bg", TelegyouTheme.bgIndex());\n'
        '                o.put("lightMode", TelegyouTheme.lightMode());\n',
        True,
    ),
], "fixes2(web-bridge)")

# ---------------------------------------------------------------------------
# 6) index.html: логотип TikTok, убрана карточка «Удалённые», веб-«Главная»
#    следует за реальной темой мода.
# ---------------------------------------------------------------------------
TIKTOK_PNG_B64 = open("mod/assets/tiktok_icon_b64.txt", encoding="ascii").read().strip()
patch(WEB, [
    (
        '      <div class="icon-badge" style="margin:0;">\U0001F3B5</div>\n',
        '      <div class="icon-badge" style="margin:0;padding:0;overflow:hidden;">'
        '<img src="data:image/png;base64,' + TIKTOK_PNG_B64 + '" width="40" height="40" '
        'style="display:block;border-radius:inherit;" /></div>\n',
        True,
    ),
    (
        '        <div class="tile-card" onclick="switchTab(1)">\n'
        '          <div class="icon-badge">\n'
        '            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="3 6 5 6 21 6"/><path d="M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6"/></svg>\n'
        '          </div>\n'
        '          <div>\n'
        '            <div class="tile-title">Удалённые</div>\n'
        '            <p class="subtext">Всё, что стёрли</p>\n'
        '          </div>\n'
        '        </div>\n',
        '',
        True,
    ),
    (
        "function syncFromNative() {\n"
        "  if (!NATIVE) return;\n"
        "  try {\n"
        "    const s = JSON.parse(NATIVE.load());\n",
        "function syncFromNative() {\n"
        "  if (!NATIVE) return;\n"
        "  try {\n"
        "    const s = JSON.parse(NATIVE.load());\n"
        "    state.nativeLight = Boolean(s.lightMode);\n",
        True,
    ),
    (
        "function applyTheme() {\n"
        "  const col = COLORS.find(c => c.id === state.color) || COLORS[0];\n"
        "  const bgObj = BACKGROUNDS.find(b => b.id === state.bg) || BACKGROUNDS[0];\n"
        "  const isLight = Boolean(col.light || bgObj.light);\n",
        "function applyTheme() {\n"
        "  const col = COLORS.find(c => c.id === state.color) || COLORS[0];\n"
        "  const bgObj = BACKGROUNDS.find(b => b.id === state.bg) || BACKGROUNDS[0];\n"
        "  const isLight = Boolean(col.light || bgObj.light || state.nativeLight);\n",
        True,
    ),
], "fixes2(web)")

PY
