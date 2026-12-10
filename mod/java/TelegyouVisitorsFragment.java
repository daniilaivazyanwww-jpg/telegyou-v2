package org.telegram.ui;

import android.content.Context;
import android.graphics.Color;
import android.widget.LinearLayout;
import android.widget.TextView;

import org.telegram.messenger.TelegyouLang;
import org.telegram.messenger.TelegyouVisitors;

import java.util.ArrayList;

/** Telegyou: список тех, кто недавно заходил в твой профиль. */
public class TelegyouVisitorsFragment extends TelegyouPage {

    private ArrayList<TelegyouVisitors.Visitor> data;
    private boolean loading = true;
    private boolean failed = false;

    @Override
    protected String pageTitle() {
        return TelegyouLang.t("Кто смотрел профиль");
    }

    @Override
    protected int dockIndex() {
        return 1;
    }

    @Override
    public boolean onFragmentCreate() {
        load();
        return super.onFragmentCreate();
    }

    private void load() {
        loading = true;
        failed = false;
        TelegyouVisitors.list(getCurrentAccount(), result -> {
            loading = false;
            failed = result == null;
            data = result;
            if (list != null) {
                rebuild();
            }
        });
    }

    private static String ago(long time) {
        if (time <= 0) {
            return "";
        }
        long s = (System.currentTimeMillis() - time) / 1000L;
        if (s < 60) {
            return TelegyouLang.t("только что");
        }
        if (s < 3600) {
            return (s / 60) + " " + TelegyouLang.t("мин. назад");
        }
        if (s < 86400) {
            return (s / 3600) + " " + TelegyouLang.t("ч. назад");
        }
        return (s / 86400) + " " + TelegyouLang.t("дн. назад");
    }

    @Override
    protected void build(final Context c, LinearLayout list) {
        if (loading) {
            list.addView(TelegyouUi.note(c, TelegyouLang.t("Загрузка…")));
            return;
        }
        if (failed) {
            list.addView(TelegyouUi.note(c, TelegyouLang.t("Не удалось связаться с сервером. Потяни назад, чтобы попробовать снова.")));
            LinearLayout retry = TelegyouUi.card(c);
            retry.addView(TelegyouUi.arrowRow(c, TelegyouLang.t("Обновить"), null, this::load));
            list.addView(retry);
            return;
        }
        if (data == null || data.isEmpty()) {
            list.addView(TelegyouUi.note(c, TelegyouLang.t("Пока никто не заходил в твой профиль.")));
            return;
        }
        LinearLayout card = TelegyouUi.card(c);
        for (int i = 0; i < data.size(); i++) {
            TelegyouVisitors.Visitor v = data.get(i);
            if (i > 0) {
                card.addView(TelegyouUi.divider(c));
            }
            LinearLayout row = new LinearLayout(c);
            row.setOrientation(LinearLayout.VERTICAL);
            row.setPadding(TelegyouUi.dp(20), TelegyouUi.dp(13), TelegyouUi.dp(20), TelegyouUi.dp(13));
            String title = v.name != null && v.name.length() > 0 ? v.name : TelegyouLang.t("Пользователь");
            row.addView(TelegyouUi.text(c, title, 16, Color.WHITE, true));
            StringBuilder sub = new StringBuilder();
            if (v.username != null && v.username.length() > 0) {
                sub.append("@").append(v.username).append("  ·  ");
            }
            sub.append(ago(v.time));
            TextView s = TelegyouUi.text(c, sub.toString(), 13.5f, 0x99FFFFFF, false);
            s.setPadding(0, TelegyouUi.dp(3), 0, 0);
            row.addView(s);
            card.addView(row);
        }
        list.addView(card);
        LinearLayout refresh = TelegyouUi.card(c);
        refresh.addView(TelegyouUi.arrowRow(c, TelegyouLang.t("Обновить"), null, this::load));
        LinearLayout.LayoutParams lp = TelegyouUi.matchWrap();
        lp.topMargin = TelegyouUi.dp(12);
        list.addView(refresh, lp);
    }
}
