package org.telegram.ui;

import android.content.Context;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.view.Gravity;
import android.view.View;
import android.widget.LinearLayout;
import android.widget.TextView;

import org.telegram.messenger.ApplicationLoader;
import org.telegram.messenger.GhostMode;
import org.telegram.messenger.NotificationsService;
import org.telegram.messenger.TelegyouLang;

import java.util.Calendar;

/**
 * Telegyou: «Квесты» — тестовая функция. Это не полноценная система наград,
 * а простой чек-лист того, что уже попробовано в моде. Прогресс каждого квеста
 * читается из реальных настроек (стрик открытий, баннер, защита, питомец),
 * ничего не придумывается искусственно.
 */
public class TelegyouQuestsFragment extends TelegyouPage {

    private static final String[] GHOST_KEYS = {"no_online", "no_typing", "no_stories", "no_read"};
    private static final int STREAK_GOAL = 3;

    private LinearLayout list;

    @Override
    protected String pageTitle() {
        return TelegyouLang.t("Квесты");
    }

    private static SharedPreferences prefs() {
        return ApplicationLoader.applicationContext.getSharedPreferences("telegyou_quests", Context.MODE_PRIVATE);
    }

    private static int today() {
        Calendar cal = Calendar.getInstance();
        return cal.get(Calendar.YEAR) * 1000 + cal.get(Calendar.DAY_OF_YEAR);
    }

    /** Отмечает сегодняшнее открытие экрана и возвращает текущий стрик дней подряд. */
    private static int touchStreak() {
        SharedPreferences p = prefs();
        int t = today();
        int lastDay = p.getInt("last_day", 0);
        int streak = p.getInt("streak", 0);
        if (lastDay == t) {
            return streak;
        }
        streak = (lastDay == t - 1) ? streak + 1 : 1;
        p.edit().putInt("last_day", t).putInt("streak", streak).apply();
        return streak;
    }

    private static boolean ghostUsed() {
        for (int i = 0; i < GHOST_KEYS.length; i++) {
            if (GhostMode.get(GHOST_KEYS[i])) {
                return true;
            }
        }
        return false;
    }

    private static boolean bannerSet() {
        try {
            return TelegyouProfileBanner.get() != null || TelegyouProfileBanner.hasVideo();
        } catch (Throwable t) {
            return false;
        }
    }

    private static boolean petNamed() {
        try {
            String name = NotificationsService.petName(ApplicationLoader.applicationContext);
            return name != null && !name.equals(NotificationsService.DEFAULT_NAME);
        } catch (Throwable t) {
            return false;
        }
    }

    private View questRow(Context c, String title, String desc, boolean done, String progress) {
        LinearLayout row = new LinearLayout(c);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(TelegyouUi.dp(20), TelegyouUi.dp(15), TelegyouUi.dp(16), TelegyouUi.dp(15));

        LinearLayout col = new LinearLayout(c);
        col.setOrientation(LinearLayout.VERTICAL);
        TextView t = TelegyouUi.text(c, title, 16, Color.WHITE, true);
        col.addView(t, TelegyouUi.matchWrap());
        TextView d = TelegyouUi.text(c, desc, 13.5f, 0x99FFFFFF, false);
        LinearLayout.LayoutParams dp = TelegyouUi.matchWrap();
        dp.topMargin = TelegyouUi.dp(2);
        col.addView(d, dp);
        row.addView(col, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        TextView status = TelegyouUi.text(c, done ? "✓" : progress, 15, done ? 0xFF6FCF97 : 0x80FFFFFF, true);
        LinearLayout.LayoutParams sp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        sp.leftMargin = TelegyouUi.dp(10);
        row.addView(status, sp);
        return row;
    }

    @Override
    protected void build(final Context c, LinearLayout outer) {
        list = outer;
        add(outer, TelegyouUi.note(c, TelegyouLang.t("Квесты — тестовая функция. Это просто чек-лист того, что уже попробовано в моде, прогресс может сбрасываться при обновлениях.")), 4);

        int streak = touchStreak();
        LinearLayout card = TelegyouUi.card(c);

        card.addView(questRow(c, TelegyouLang.t("Открой Telegyou 3 дня подряд"),
                TelegyouLang.t("Просто заходи в приложение каждый день"),
                streak >= STREAK_GOAL, Math.min(streak, STREAK_GOAL) + "/" + STREAK_GOAL));
        card.addView(TelegyouUi.divider(c));

        card.addView(questRow(c, TelegyouLang.t("Поставь баннер профиля"),
                TelegyouLang.t("Фото или видео в «Баннер»"),
                bannerSet(), "0/1"));
        card.addView(TelegyouUi.divider(c));

        card.addView(questRow(c, TelegyouLang.t("Включи что-нибудь в «Защите»"),
                TelegyouLang.t("Например, Режим призрака"),
                ghostUsed(), "0/1"));
        card.addView(TelegyouUi.divider(c));

        card.addView(questRow(c, TelegyouLang.t("Дай питомцу имя"),
                TelegyouLang.t("В настройках питомца"),
                petNamed(), "0/1"));

        add(outer, card, 6);
    }

    private void add(LinearLayout l, View v, int topDp) {
        LinearLayout.LayoutParams p = TelegyouUi.matchWrap();
        p.topMargin = TelegyouUi.dp(topDp);
        l.addView(v, p);
    }

    @Override
    public void onResume() {
        super.onResume();
        rebuild();
    }
}
