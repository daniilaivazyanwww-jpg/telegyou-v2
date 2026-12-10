package org.telegram.messenger;

import org.json.JSONArray;
import org.json.JSONObject;
import org.telegram.tgnet.ConnectionsManager;
import org.telegram.tgnet.TLRPC;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLDecoder;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/** Telegyou: "кто смотрел профиль" — использует тот же сервер, что и баннеры. */
public class TelegyouVisitors {

    private static final String SERVER = "https://telegyou-banners.worcoutapptmwww.workers.dev";
    private static final long COOLDOWN_MS = 6 * 60 * 60 * 1000L; // не долбим сервер при каждом открытии профиля
    private static final HashSet<Long> REPORTING = new HashSet<>();
    private static final ExecutorService NET = Executors.newFixedThreadPool(2);

    public static class Visitor {
        public long id;
        public String name = "";
        public String username = "";
        public String photo = "";
        public long time;
    }

    private static android.content.SharedPreferences prefs() {
        return ApplicationLoader.applicationContext.getSharedPreferences("telegyou_visitors", 0);
    }

    /** Вызывается при открытии чужого профиля. Свои просмотры не шлём. */
    public static void report(final int account, final long profileUserId) {
        long self = UserConfig.getInstance(account).getClientUserId();
        if (profileUserId <= 0 || profileUserId == self) {
            return;
        }
        long last = prefs().getLong("last_" + profileUserId, 0);
        if (System.currentTimeMillis() - last < COOLDOWN_MS) {
            return;
        }
        if (!REPORTING.add(profileUserId)) {
            return;
        }
        withInitData(account, initData -> {
            REPORTING.remove(profileUserId);
            if (initData == null) {
                return;
            }
            NET.execute(() -> {
                HttpURLConnection c = null;
                try {
                    c = open("/visit/" + profileUserId, "POST");
                    c.setRequestProperty("x-init-data", initData);
                    c.setDoOutput(true);
                    c.setFixedLengthStreamingMode(0);
                    c.getOutputStream().close();
                    int code = c.getResponseCode();
                    if (code == 200) {
                        prefs().edit().putLong("last_" + profileUserId, System.currentTimeMillis()).apply();
                    }
                } catch (Throwable t) {
                    FileLog.e(t);
                } finally {
                    if (c != null) {
                        c.disconnect();
                    }
                }
            });
        });
    }

    /** done получает список (может быть пустым) или null при ошибке связи. Вызывать с UI-потока. */
    public static void list(final int account, final Utilities.Callback<ArrayList<Visitor>> done) {
        withInitData(account, initData -> {
            if (initData == null) {
                AndroidUtilities.runOnUIThread(() -> done.run(null));
                return;
            }
            NET.execute(() -> {
                ArrayList<Visitor> out = null;
                HttpURLConnection c = null;
                try {
                    c = open("/visitors", "GET");
                    c.setRequestProperty("x-init-data", initData);
                    if (c.getResponseCode() == 200) {
                        String body = new String(read(c.getInputStream(), 200 * 1024), "UTF-8");
                        JSONArray arr = new JSONArray(body);
                        out = new ArrayList<>();
                        for (int i = 0; i < arr.length(); i++) {
                            JSONObject o = arr.getJSONObject(i);
                            Visitor v = new Visitor();
                            v.id = o.optLong("id");
                            v.name = o.optString("name", "");
                            v.username = o.optString("username", "");
                            v.photo = o.optString("photo", "");
                            v.time = o.optLong("time");
                            out.add(v);
                        }
                    }
                } catch (Throwable t) {
                    FileLog.e(t);
                } finally {
                    if (c != null) {
                        c.disconnect();
                    }
                }
                final ArrayList<Visitor> result = out;
                AndroidUtilities.runOnUIThread(() -> done.run(result));
            });
        });
    }

    // ---------------------------------------------------------------------
    // Получение подписанного Telegram initData через WebApp бота сервера —
    // тот же приём, что и TelegyouBannerNet.
    // ---------------------------------------------------------------------

    private static void withInitData(final int account, final Utilities.Callback<String> done) {
        NET.execute(() -> {
            String name = null;
            HttpURLConnection c = null;
            try {
                c = open("/bot", "GET");
                if (c.getResponseCode() == 200) {
                    name = new String(read(c.getInputStream(), 200), "UTF-8").trim().replace("@", "");
                }
            } catch (Throwable t) {
                FileLog.e(t);
                done.run(null);
                return;
            } finally {
                if (c != null) {
                    c.disconnect();
                }
            }
            if (name == null || !name.matches("[A-Za-z0-9_]{4,32}")) {
                done.run(null);
                return;
            }
            final String bot = name;
            AndroidUtilities.runOnUIThread(() -> MessagesController.getInstance(account).getUserNameResolver().resolve(bot, peerId -> {
                MessagesController mc = MessagesController.getInstance(account);
                TLRPC.User user = peerId == null || peerId <= 0 ? null : mc.getUser(peerId);
                if (user == null || !user.bot) {
                    done.run(null);
                    return;
                }
                TLRPC.TL_messages_requestMainWebView req = new TLRPC.TL_messages_requestMainWebView();
                req.peer = mc.getInputPeer(user.id);
                req.bot = mc.getInputUser(user);
                req.platform = "android";
                ConnectionsManager.getInstance(account).sendRequest(req, (response, error) -> {
                    if (!(response instanceof TLRPC.TL_webViewResultUrl)) {
                        done.run(null);
                        return;
                    }
                    final String url = ((TLRPC.TL_webViewResultUrl) response).url;
                    NET.execute(() -> {
                        try {
                            int a = url.indexOf("tgWebAppData=");
                            if (a < 0) {
                                done.run(null);
                                return;
                            }
                            a += "tgWebAppData=".length();
                            int b = url.indexOf('&', a);
                            String initData = URLDecoder.decode(b < 0 ? url.substring(a) : url.substring(a, b), "UTF-8");
                            done.run(initData);
                        } catch (Throwable t) {
                            FileLog.e(t);
                            done.run(null);
                        }
                    });
                });
            }));
        });
    }

    private static HttpURLConnection open(String path, String method) throws Exception {
        HttpURLConnection c = (HttpURLConnection) new URL(SERVER + path).openConnection();
        c.setRequestMethod(method);
        c.setConnectTimeout(10000);
        c.setReadTimeout(20000);
        return c;
    }

    private static byte[] read(InputStream in, int max) throws Exception {
        try (InputStream s = in) {
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] buf = new byte[8192];
            int n;
            while ((n = s.read(buf)) > 0) {
                out.write(buf, 0, n);
                if (out.size() > max) {
                    throw new IllegalStateException("too big");
                }
            }
            return out.toByteArray();
        }
    }
}
