package org.telegram.ui;

import android.content.Context;
import android.content.SharedPreferences;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Path;
import android.os.SystemClock;
import android.view.MotionEvent;
import android.view.View;

import org.telegram.messenger.AndroidUtilities;
import org.telegram.messenger.ApplicationLoader;
import org.telegram.ui.ActionBar.Theme;

import java.util.ArrayList;
import java.util.Random;

/**
 * Telegyou: на нижней панели (докбаре) постепенно собирается настоящий сугроб
 * (растущий со временем белый нанос вдоль верхнего края панели), а при
 * нажатии/свайпе по панели он осыпается вниз отдельными снежинками.
 * Чисто декоративный слой: никогда не перехватывает касания (onTouchEvent
 * всегда возвращает false), поэтому кнопки навигации под ним продолжают
 * работать как обычно. Если снег выключен в настройках — сугроб не растёт и
 * не рисуется.
 */
public class TelegyouDockSnow extends View {

    private static final int COLS = 22;
    private static final long GROW_MS = 420;
    private static final float MAX_H_DP = 13f;

    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Path path = new Path();
    private final Random random = new Random();
    private final float[] colH = new float[COLS];
    private final ArrayList<Flake> falling = new ArrayList<>();
    private long lastGrow;
    private long lastFrame;
    private boolean animating;
    private boolean seeded;

    /**
     * Сугроб сразу выглядит «уже собравшимся» и одинаково на любой панели,
     * а не растёт случайно с нуля несколько секунд — иначе один и тот же
     * сугроб на разных скриншотах выглядел то россыпью точек, то сплошным
     * настом, в зависимости от того, сколько панель уже была открыта.
     */
    private void seedIfNeeded(int w) {
        if (seeded || w <= 0) {
            return;
        }
        seeded = true;
        Random seedRandom = new Random(0x5E07 + COLS);
        float maxH = AndroidUtilities.density * MAX_H_DP;
        float base = maxH * 0.58f;
        float prev = base;
        for (int i = 0; i < COLS; i++) {
            float jitter = (seedRandom.nextFloat() - 0.5f) * maxH * 0.3f;
            float v = prev * 0.5f + (base + jitter) * 0.5f;
            v = Math.max(maxH * 0.24f, Math.min(maxH * 0.86f, v));
            colH[i] = v;
            prev = v;
        }
    }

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
        if (event.getActionMasked() == MotionEvent.ACTION_DOWN && (hasPile() || !falling.isEmpty())) {
            shed();
        }
        return false;
    }

    private boolean hasPile() {
        for (float v : colH) {
            if (v > 0.5f) {
                return true;
            }
        }
        return false;
    }

    private void shed() {
        int w = getWidth();
        if (w <= 0) {
            return;
        }
        float stepX = w / (float) (COLS - 1);
        for (int i = 0; i < COLS; i++) {
            if (colH[i] < 1f) {
                continue;
            }
            Flake f = new Flake();
            f.x = i * stepX;
            f.y = colH[i];
            f.r = AndroidUtilities.density * (1.3f + random.nextFloat() * 1.6f);
            f.vy = AndroidUtilities.density * (70f + random.nextFloat() * 90f);
            f.vx = (random.nextFloat() - 0.5f) * AndroidUtilities.density * 70f;
            falling.add(f);
            colH[i] = 0f;
        }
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
            java.util.Arrays.fill(colH, 0f);
            falling.clear();
            seeded = false;
            return;
        }
        seedIfNeeded(w);
        long now = SystemClock.uptimeMillis();
        float dt = lastFrame == 0 ? 0 : Math.min(0.1f, (now - lastFrame) / 1000f);
        lastFrame = now;

        float maxH = AndroidUtilities.density * MAX_H_DP;
        if (now - lastGrow > GROW_MS) {
            lastGrow = now;
            int i = random.nextInt(COLS);
            float bump = AndroidUtilities.density * (0.6f + random.nextFloat() * 1.1f);
            colH[i] = Math.min(maxH, colH[i] + bump);
            if (i > 0) {
                colH[i - 1] = Math.min(maxH, colH[i - 1] + bump * 0.45f);
            }
            if (i < COLS - 1) {
                colH[i + 1] = Math.min(maxH, colH[i + 1] + bump * 0.45f);
            }
        }

        boolean dark = true;
        try {
            dark = Theme.isCurrentThemeDark();
        } catch (Throwable ignored) {
        }
        int snowColor = dark ? 0xFFFFFFFF : 0xFF8FB8F0;
        paint.setColor(snowColor);
        paint.setAlpha(225);

        float stepX = w / (float) (COLS - 1);
        path.reset();
        path.moveTo(0, 0);
        path.lineTo(0, colH[0]);
        float prevX = 0, prevY = colH[0];
        for (int i = 1; i < COLS; i++) {
            float x = i * stepX;
            float y = colH[i];
            float midX = (prevX + x) / 2f;
            float midY = (prevY + y) / 2f;
            path.quadTo(prevX, prevY, midX, midY);
            prevX = x;
            prevY = y;
        }
        path.lineTo(w, prevY);
        path.lineTo(w, 0);
        path.close();
        canvas.drawPath(path, paint);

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
