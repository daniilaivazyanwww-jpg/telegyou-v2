#!/bin/bash
# Единый светлый стиль везде, слияние дублирующих экранов, починка баннера,
# стабильнее видео-баннер, возврат питомца на главный экран, авто-подключение прокси.
python3 - <<'PY'
import re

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
# 1) Единая светлая тема: новый фон "Светлый" в TelegyouTheme + авто-адаптация
#    текста/карточек/разделителей в TelegyouUi, когда он выбран.
# ---------------------------------------------------------------------------
patch(MSG + "TelegyouTheme.java", [
    (
        '    public static final String[] BG_NAMES = {\n'
        '            "\\u0427\\u0451\\u0440\\u043d\\u044b\\u0439", "\\u0413\\u0440\\u0430\\u0444\\u0438\\u0442", "\\u041f\\u043e\\u043b\\u043d\\u043e\\u0447\\u044c", "\\u0411\\u043e\\u0440\\u0434\\u043e", "\\u0425\\u0432\\u043e\\u044f", "\\u0418\\u043d\\u0434\\u0438\\u0433\\u043e", "\\u041e\\u043a\\u0435\\u0430\\u043d", "\\u041c\\u043e\\u043a\\u043a\\u043e"\n'
        '    };\n'
        '    public static final int[] BGS = {\n'
        '            0xFF000000, 0xFF111113, 0xFF070B1E, 0xFF1A080E, 0xFF06140D, 0xFF0F0828, 0xFF05141C, 0xFF16100C\n'
        '    };\n',
        '    public static final String[] BG_NAMES = {\n'
        '            "\\u0427\\u0451\\u0440\\u043d\\u044b\\u0439", "\\u0413\\u0440\\u0430\\u0444\\u0438\\u0442", "\\u041f\\u043e\\u043b\\u043d\\u043e\\u0447\\u044c", "\\u0411\\u043e\\u0440\\u0434\\u043e", "\\u0425\\u0432\\u043e\\u044f", "\\u0418\\u043d\\u0434\\u0438\\u0433\\u043e", "\\u041e\\u043a\\u0435\\u0430\\u043d", "\\u041c\\u043e\\u043a\\u043a\\u043e", "\\u0421\\u0432\\u0435\\u0442\\u043b\\u044b\\u0439"\n'
        '    };\n'
        '    public static final int[] BGS = {\n'
        '            0xFF000000, 0xFF111113, 0xFF070B1E, 0xFF1A080E, 0xFF06140D, 0xFF0F0828, 0xFF05141C, 0xFF16100C, 0xFFF5F5F7\n'
        '    };\n'
        '    /** telegyou:unify — индекс светлого фона (совпадает с веб-экраном "Светлый"). */\n'
        '    public static final int LIGHT_BG_INDEX = BGS.length - 1;\n',
        True,
    ),
    (
        '    public static int bgColor() {\n'
        '        return BGS[bgIndex()];\n'
        '    }\n',
        '    public static int bgColor() {\n'
        '        return BGS[bgIndex()];\n'
        '    }\n\n'
        '    /** telegyou:unify — выбран ли светлый фон: от этого зависит цвет текста/карточек нативных экранов. */\n'
        '    public static boolean lightMode() {\n'
        '        return bgIndex() == LIGHT_BG_INDEX;\n'
        '    }\n',
        True,
    ),
], "unify(theme)")

patch(UI + "TelegyouUi.java", [
    (
        '    public static TextView text(Context c, String s, float sp, int color, boolean bold) {\n'
        '        TextView t = new TextView(c);\n'
        '        t.setText(org.telegram.messenger.TelegyouLang.t(s));\n'
        '        t.setTextSize(sp);\n'
        '        t.setTextColor(color);\n',
        '    /** telegyou:unify — в светлой теме белые/почти-белые цвета заменяются на тёмные, альфа сохраняется. */\n'
        '    public static int fg(int color) {\n'
        '        if (!TelegyouTheme.lightMode()) {\n'
        '            return color;\n'
        '        }\n'
        '        int r = Color.red(color), g = Color.green(color), b = Color.blue(color);\n'
        '        int max = Math.max(r, Math.max(g, b)), min = Math.min(r, Math.min(g, b));\n'
        '        int sat = max - min;\n'
        '        // telegyou:unify — только почти-белый/серый и яркий цвет считаем "белым" — насыщенные цвета (красный/зелёный статус и т.п.) не трогаем\n'
        '        if (sat > 40 || max < 208) {\n'
        '            return color;\n'
        '        }\n'
        '        return (color & 0xFF000000) | (max >= 240 ? 0x1C1C1E : 0x3C3C43);\n'
        '    }\n\n'
        '    public static TextView text(Context c, String s, float sp, int color, boolean bold) {\n'
        '        TextView t = new TextView(c);\n'
        '        t.setText(org.telegram.messenger.TelegyouLang.t(s));\n'
        '        t.setTextSize(sp);\n'
        '        t.setTextColor(fg(color));\n',
        True,
    ),
    (
        '    public static GradientDrawable glass(float radiusDp) {\n'
        '        boolean gl = TelegyouTheme.glass();\n'
        '        int[] cols = gl ? new int[]{0x30FFFFFF, 0x0CFFFFFF} : new int[]{0xFF222226, 0xFF18181B};\n'
        '        GradientDrawable g = new GradientDrawable(GradientDrawable.Orientation.TL_BR, cols);\n'
        '        g.setCornerRadius(dp(radiusDp));\n'
        '        g.setStroke(Math.max(1, dp(1)), gl ? 0x38FFFFFF : 0x16FFFFFF);\n'
        '        return g;\n'
        '    }\n',
        '    public static GradientDrawable glass(float radiusDp) {\n'
        '        GradientDrawable g;\n'
        '        if (TelegyouTheme.lightMode()) {\n'
        '            // telegyou:unify — в светлой теме карточки сплошные белые, без стеклянного эффекта\n'
        '            g = new GradientDrawable(GradientDrawable.Orientation.TL_BR, new int[]{0xFFFFFFFF, 0xFFFAFAFE});\n'
        '            g.setCornerRadius(dp(radiusDp));\n'
        '            g.setStroke(Math.max(1, dp(1)), 0x14000000);\n'
        '            return g;\n'
        '        }\n'
        '        boolean gl = TelegyouTheme.glass();\n'
        '        int[] cols = gl ? new int[]{0x30FFFFFF, 0x0CFFFFFF} : new int[]{0xFF222226, 0xFF18181B};\n'
        '        g = new GradientDrawable(GradientDrawable.Orientation.TL_BR, cols);\n'
        '        g.setCornerRadius(dp(radiusDp));\n'
        '        g.setStroke(Math.max(1, dp(1)), gl ? 0x38FFFFFF : 0x16FFFFFF);\n'
        '        return g;\n'
        '    }\n',
        True,
    ),
    (
        '    public static View divider(Context c) {\n'
        '        View v = new View(c);\n'
        '        v.setBackgroundColor(0x14FFFFFF);\n',
        '    public static View divider(Context c) {\n'
        '        View v = new View(c);\n'
        '        v.setBackgroundColor(TelegyouTheme.lightMode() ? 0x1A000000 : 0x14FFFFFF);\n',
        True,
    ),
    (
        '        Icon ch = new Icon(c, CHEV, 0x80FFFFFF);\n',
        '        Icon ch = new Icon(c, CHEV, fg(0x80FFFFFF));\n',
        True,
    ),
    (
        '            }\n'
        '            blob.setShader(shader);\n',
        '            }\n'
        '            if (TelegyouTheme.lightMode()) {\n'
        '                strength = Math.max(10, strength / 3); // telegyou:unify\n'
        '            }\n'
        '            blob.setShader(shader);\n',
        True,
    ),
    (
        '            if (gl) {\n',
        '            if (gl && !TelegyouTheme.lightMode()) {\n',
        True,
    ),
], "unify(ui)")

patch(UI + "TelegyouPage.java", [
    (
        '        TelegyouUi.Icon arrow = new TelegyouUi.Icon(context, TelegyouUi.BACK, Color.WHITE);',
        '        TelegyouUi.Icon arrow = new TelegyouUi.Icon(context, TelegyouUi.BACK, TelegyouUi.fg(Color.WHITE));',
        True,
    ),
], "unify(page)")

# ---------------------------------------------------------------------------
# 2) "Внешний вид" (web, фото 6) и "Архив" (web, фото 3) больше не отдельные
#    web-экраны — сразу открывают единый родной экран (фото 2 / фото 4).
# ---------------------------------------------------------------------------
patch(WEB, [
    (
        "function switchTab(idx) {\n"
        "  pickedIcon = null;\n",
        "function switchTab(idx) {\n"
        "  // telegyou:unify — вкладки «Внешний вид» и «Архив» теперь всегда открывают единый родной экран,\n"
        "  // чтобы не было двух разных экранов с одним и тем же названием.\n"
        "  if (idx === 2) { nativeOpen('colors'); return; }\n"
        "  if (idx === 3) { nativeOpen('archive'); return; }\n"
        "  pickedIcon = null;\n",
        True,
    ),
    (
        "      <div class=\"card row-card\" onclick=\"nativeOpen('proxy')\">\n"
        "        <div class=\"icon-badge\" style=\"margin:0;\">\U0001F310</div>\n"
        "        <div><div class=\"tile-title\">Бесплатный прокси</div><p class=\"subtext\">Авто-подбор сервера для Telegyou</p></div>\n"
        "      </div>\n",
        "      <div class=\"card row-card\" onclick=\"nativeOpen('proxy')\">\n"
        "        <div class=\"icon-badge\" style=\"margin:0;\">\U0001F310</div>\n"
        "        <div><div class=\"tile-title\">Бесплатный прокси</div><p class=\"subtext\">Авто-подбор сервера для Telegyou</p></div>\n"
        "      </div>\n\n"
        "      <div class=\"card row-card\" onclick=\"nativeOpen('pet')\">\n"
        "        <div class=\"icon-badge\" style=\"margin:0;\">\U0001F43E</div>\n"
        "        <div><div class=\"tile-title\">Питомец</div><p class=\"subtext\">Пипа в уведомлениях</p></div>\n"
        "      </div>\n",
        True,
    ),
], "unify(web main)")

# ---------------------------------------------------------------------------
# 3) Мост WebView -> нативные экраны: добавляем "pet".
# ---------------------------------------------------------------------------
patch(UI + "TelegyouWebFragment.java", [
    (
        '                } else if ("archive".equals(page)) {\n'
        '                    presentFragment(new TelegyouArchiveFragment());\n',
        '                } else if ("archive".equals(page)) {\n'
        '                    presentFragment(new TelegyouArchiveFragment());\n'
        '                } else if ("pet".equals(page)) {\n'
        '                    presentFragment(new TelegyouPetFragment());\n',
        True,
    ),
], "unify(bridge)")

# ---------------------------------------------------------------------------
# 4) Баннер профиля: выбор нового фото больше не требует сначала удалять
#    старый видео-баннер — новое фото реально его заменяет.
# ---------------------------------------------------------------------------
patch(MSG + "TelegyouProfileBanner.java", [
    (
        "    public static synchronized boolean save(Bitmap b) {",
        "    /** telegyou:unify — пользователь выбрал новое ФОТО взамен старого баннера (вкл. видео):\n"
        "     * старое видео нужно снять явно, иначе draw() продолжит крутить его вместо нового фото,\n"
        "     * и пользователю кажется, что нужно сначала удалить старый баннер. */\n"
        "    public static boolean replaceWithPhoto(Bitmap b) {\n"
        "        boolean ok = save(b);\n"
        "        if (ok) {\n"
        "            removeVideo();\n"
        "        }\n"
        "        return ok;\n"
        "    }\n\n"
        "    public static synchronized boolean save(Bitmap b) {",
        True,
    ),
], "unify(banner store)")

patch(UI + "TelegyouBannerFragment.java", [
    (
        "TelegyouProfileBanner.save(ImageLoader.loadBitmap(null, uri, 1440, 1440, true))",
        "TelegyouProfileBanner.replaceWithPhoto(ImageLoader.loadBitmap(null, uri, 1440, 1440, true))",
        False,
    ),
], "unify(banner fragment)")

# ---------------------------------------------------------------------------
# 5) Видео-баннер: меньше кадров/разрешение — меньше памяти, меньше подвисаний.
# ---------------------------------------------------------------------------
patch(MSG + "TelegyouBannerVideo.java", [
    (
        "    private static final int TARGET_FPS = 8;\n"
        "    private static final int FRAME_INTERVAL_MS = 1000 / TARGET_FPS;\n"
        "    private static final int FRAME_MAX_WIDTH = 480;\n",
        "    // telegyou:unify — меньше кадров и меньше разрешение — меньше памяти на анимацию, реже подвисает/фризит\n"
        "    private static final int TARGET_FPS = 6;\n"
        "    private static final int FRAME_INTERVAL_MS = 1000 / TARGET_FPS;\n"
        "    private static final int FRAME_MAX_WIDTH = 360;\n",
        True,
    ),
], "unify(banner video)")

# ---------------------------------------------------------------------------
# 6) Прокси: при открытии страницы, если список не пуст и прокси ещё не
#    включён, сразу проверяем скорость и подключаемся к лучшему (меньше тапов).
# ---------------------------------------------------------------------------
patch(UI + "TelegyouProxyFragment.java", [
    (
        "    private boolean testing = false;\n",
        "    private boolean testing = false;\n"
        "    private boolean autoConnectOnFinish = false; // telegyou:unify\n",
        True,
    ),
    (
        "                            left[0]--;\n"
        "                            if (left[0] == 0) {\n"
        "                                testing = false;\n"
        "                                if (pings == arr) {\n"
        "                                    int best = -1;\n"
        "                                    for (int k = 0; k < arr.length; k++) {\n"
        "                                        if (arr[k] >= 0 && (best < 0 || arr[k] < arr[best])) {\n"
        "                                            best = k;\n"
        "                                        }\n"
        "                                    }\n"
        "                                    bestIndex = best;\n"
        "                                }\n"
        "                            }\n"
        "                            renderList();\n",
        "                            left[0]--;\n"
        "                            if (left[0] == 0) {\n"
        "                                testing = false;\n"
        "                                if (pings == arr) {\n"
        "                                    int best = -1;\n"
        "                                    for (int k = 0; k < arr.length; k++) {\n"
        "                                        if (arr[k] >= 0 && (best < 0 || arr[k] < arr[best])) {\n"
        "                                            best = k;\n"
        "                                        }\n"
        "                                    }\n"
        "                                    bestIndex = best;\n"
        "                                }\n"
        "                                // telegyou:unify — автоподключение после автоматической проверки при открытии страницы\n"
        "                                if (autoConnectOnFinish) {\n"
        "                                    autoConnectOnFinish = false;\n"
        "                                    connectBest();\n"
        "                                }\n"
        "                            }\n"
        "                            renderList();\n",
        True,
    ),
    (
        "), 12);\n"
        "    }\n"
        "}",
        "), 12);\n\n"
        "        // telegyou:unify — если список уже есть, а прокси сейчас выключен — сразу пробуем и подключаемся к лучшему, без лишних тапов\n"
        "        if (!links.isEmpty() && !isOn()) {\n"
        "            autoConnectOnFinish = true;\n"
        "            checkAll();\n"
        "        }\n"
        "    }\n"
        "}",
        True,
    ),
], "unify(proxy autopick)")

PY
