package org.telegram.ui;

import android.content.Context;
import android.content.SharedPreferences;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.os.SystemClock;
import android.view.MotionEvent;
import android.view.View;

import org.telegram.messenger.AndroidUtilities;
import org.telegram.messenger.ApplicationLoader;
import org.telegram.ui.ActionBar.Theme;

import java.util.ArrayList;
import java.util.Random;

/**
 * Telegyou: на нижней панели (докбаре) постепенно собирается снег, а при
 * нажатии/свайпе по панели он осыпается вниз. Чисто декоративный слой:
 * никогда не перехватывает касания (onTouchEvent всегда возвращает false),
 * поэтому кнопки навигации под ним продолжают работать как обычно.
 * Если снег выключен в настройках — сугроб не растёт и не рисуется.
 */
public class TelegyouDockSnow extends View {

    private static final long GROW_MS = 2600;
    private static final int MAX_FLAKES = 16;

    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Random random = new Random();
    private final ArrayList<Flake> resting = new ArrayList<>();
    private final ArrayList<Flake> falling = new ArrayList<>();
    private long lastGrow;
    private long lastFrame;
    private boolean animating;

    private static class Flake {
        float x, y, r, vx, vy;
        int alpha = 255;
    }

    public TelegyouDockSnow(Context c) {
        super(c);
        setWillNotDraw(false);
        setClickable(false);
        setFocusable(false);
        setImportantForAccessibility(IMPORTANT_FOR_ACCESSIBILITY_NO);
    }

    private static SharedPreferences prefs() {
        return ApplicationLoader.applicationContext.getSharedPreferences("telegyou_newyear", Context.MODE_PRIVATE);
    }

    private static boolean isOn() {
        try {
            return prefs().getBoolean("snow", true);
        } catch (Throwable t) {
            return true;
        }
    }

    @Override
    protected void onMeasure(int widthMeasureSpec, int heightMeasureSpec) {
        // Этот View всегда лежит в FrameLayout, который сам измеряется как
        // WRAP_CONTENT (докбар снаружи получает WRAP_CONTENT по высоте).
        // Без своего onMeasure View с MATCH_PARENT-высотой в такой ситуации
        // "просит" всю доступную высоту экрана (AT_MOST -> specSize),
        // раздувая обёртку докбара на весь экран и визуально утягивая
        // панель наверх. Поэтому высоту ограничиваем разумным значением,
        // равным высоте самого докбара (контент + отступы).
        int w = MeasureSpec.getSize(widthMeasureSpec);
        int hMode = MeasureSpec.getMode(heightMeasureSpec);
        int hSize = MeasureSpec.getSize(heightMeasureSpec);
        int h = AndroidUtilities.dp(80);
        if (hMode == MeasureSpec.EXACTLY) {
            h = hSize;
        } else if (hMode == MeasureSpec.AT_MOST) {
            h = Math.min(h, hSize);
        }
        setMeasuredDimension(w, h);
    }

    @Override
    public boolean onTouchEvent(MotionEvent event) {
        if (event.getActionMasked() == MotionEvent.ACTION_DOWN && (!resting.isEmpty() || !falling.isEmpty())) {
            shed();
        }
        return false;
    }

    private void shed() {
        if (resting.isEmpty()) {
            return;
        }
        for (int i = 0; i < resting.size(); i++) {
            Flake f = resting.get(i);
            f.vy = AndroidUtilities.density * (70f + random.nextFloat() * 90f);
            f.vx = (random.nextFloat() - 0.5f) * AndroidUtilities.density * 70f;
            falling.add(f);
        }
        resting.clear();
        animating = true;
        lastFrame = 0;
        invalidate();
    }

    @Override
    protected void onDraw(Canvas canvas) {
        int w = getWidth();
        int h = getHeight();
        if (w <= 0 || h <= 0) {
            return;
        }
        if (!isOn()) {
            resting.clear();
            falling.clear();
            return;
        }
        long now = SystemClock.uptimeMillis();
        float dt = lastFrame == 0 ? 0 : Math.min(0.1f, (now - lastFrame) / 1000f);
        lastFrame = now;

        if (!animating && resting.size() < MAX_FLAKES && now - lastGrow > GROW_MS) {
            lastGrow = now;
            Flake f = new Flake();
            f.x = random.nextFloat() * w;
            f.y = AndroidUtilities.density * (2 + random.nextFloat() * 7);
            f.r = AndroidUtilities.density * (1.1f + random.nextFloat() * 1.5f);
            resting.add(f);
        }

        boolean dark = true;
        try {
            dark = Theme.isCurrentThemeDark();
        } catch (Throwable ignored) {
        }
        paint.setColor(dark ? 0xFFFFFFFF : 0xFF8FB8F0);

        for (int i = 0; i < resting.size(); i++) {
            Flake f = resting.get(i);
            paint.setAlpha(215);
            canvas.drawCircle(f.x, f.y, f.r, paint);
        }

        boolean stillFalling = false;
        for (int i = falling.size() - 1; i >= 0; i--) {
            Flake f = falling.get(i);
            f.y += f.vy * dt;
            f.x += f.vx * dt;
            f.vy += AndroidUtilities.density * 260f * dt;
            f.alpha -= (int) (dt * 560);
            if (f.y - f.r > h || f.alpha <= 0) {
                falling.remove(i);
                continue;
            }
            paint.setAlpha(Math.max(0, Math.min(255, f.alpha)));
            canvas.drawCircle(f.x, f.y, f.r, paint);
            stillFalling = true;
        }
        animating = stillFalling;

        postInvalidateDelayed(33);
    }

    @Override
    protected void onWindowVisibilityChanged(int visibility) {
        super.onWindowVisibilityChanged(visibility);
        if (visibility == VISIBLE) {
            lastFrame = 0;
            invalidate();
        }
    }
}
