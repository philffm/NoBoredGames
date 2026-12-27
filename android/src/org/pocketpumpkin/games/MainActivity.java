package org.pocketpumpkin.games;

import android.app.Activity;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.WindowManager;
import android.webkit.WebResourceRequest;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.Inet4Address;
import java.net.InetAddress;
import java.net.NetworkInterface;
import java.util.Collections;
import org.json.JSONObject;

/** The table: the games server runs as a child process, the host screen and the player page are web views. */
public class MainActivity extends Activity {
    private static final String LOCAL = "http://127.0.0.1:8765/";
    private final Handler handler = new Handler(Looper.getMainLooper());
    private Process server;
    private Radio radio;
    private WebView web;
    private boolean onHost = true;
    private String url = "", qr = "";

    @Override protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        web = new WebView(this);
        web.getSettings().setJavaScriptEnabled(true);
        web.getSettings().setDomStorageEnabled(true);
        web.getSettings().setMediaPlaybackRequiresUserGesture(false);
        web.setWebViewClient(new WebViewClient() {
            @Override public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) {
                String u = r.getUrl().toString();
                if (!u.startsWith(LOCAL)) return true;   // nothing outside the table
                onHost = false;
                return false;
            }
            @Override public void onPageFinished(WebView v, String u) {
                if (!onHost && u.startsWith(LOCAL)) v.evaluateJavascript(asset("kinds.js") + asset("hostbar.js"), null);
            }
        });
        android.widget.FrameLayout root = new android.widget.FrameLayout(this);
        root.setOnApplyWindowInsetsListener((v, in) -> {   // Android 15 draws apps under the status and navigation bars
            v.setPadding(in.getSystemWindowInsetLeft(), in.getSystemWindowInsetTop(), in.getSystemWindowInsetRight(), in.getSystemWindowInsetBottom());
            return in;
        });
        root.addView(web);
        setContentView(root);
        startServer();
        startRadio();
        showHost();
        tick();
    }

    private void startServer() {
        radioDir().mkdirs();
        try {
            String bin = getApplicationInfo().nativeLibraryDir + "/libgames.so";
            server = new ProcessBuilder(bin, "8765", "out=" + new File(getFilesDir(), "table"),
                    "radio=" + radioDir(), "clip=" + clip())
                    .redirectErrorStream(true).redirectOutput(new File(getFilesDir(), "log")).start();
        } catch (IOException e) {
            server = null;
        }
    }

    private File radioDir() { return new File(getFilesDir(), "radio"); }
    private File clip() { return new File(getCacheDir(), "backspin-clip.mp3"); }

    private void startRadio() {   // Backspin's radio; the server asks it through files in radioDir()
        radio = new Radio(radioDir(), clip(), asset("stations.txt"));
        radio.start();
    }

    private void showHost() {
        onHost = true;
        web.loadDataWithBaseURL(LOCAL, asset("host.html").replace("/*KINDS*/", asset("kinds.js")), "text/html", "UTF-8", null);
    }

    private String asset(String name) {
        try (InputStream in = getAssets().open(name)) {
            return new String(read(in), "UTF-8");
        } catch (IOException e) {
            throw new IllegalStateException(e);
        }
    }

    private static byte[] read(InputStream in) throws IOException {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        byte[] b = new byte[4096];
        for (int n; (n = in.read(b)) > 0; ) out.write(b, 0, n);
        return out.toByteArray();
    }

    /** The address others on the same network reach: Wi-Fi or the phone's own hotspot, never mobile data. */
    private static String address() {
        try {
            for (NetworkInterface n : Collections.list(NetworkInterface.getNetworkInterfaces())) {
                if (!n.isUp() || !n.getName().matches("(wlan|swlan|ap|eth)\\d.*")) continue;
                for (InetAddress a : Collections.list(n.getInetAddresses()))
                    if (a instanceof Inet4Address && a.isSiteLocalAddress()) return a.getHostAddress();
            }
        } catch (Exception ignored) { }
        return null;
    }

    private String code(String text) {
        try {
            Process p = new ProcessBuilder(getApplicationInfo().nativeLibraryDir + "/libgames.so", "qr", text).start();
            try (InputStream in = p.getInputStream()) { return new String(read(in), "US-ASCII"); }
        } catch (IOException e) {
            return "";
        }
    }

    private void tick() {
        if (onHost) {
            String ip = address(), now = ip == null ? "" : "http://" + ip + ":8765/";
            if (!now.equals(url)) { url = now; qr = now.isEmpty() ? "" : code(now); }
            String table = "";
            try (InputStream in = new FileInputStream(new File(getFilesDir(), "table"))) { table = new String(read(in), "UTF-8"); }
            catch (IOException ignored) { }
            try {
                JSONObject s = new JSONObject().put("url", url).put("qr", qr).put("table", table);
                web.evaluateJavascript("window.update&&update(" + s + ")", null);
            } catch (org.json.JSONException ignored) { }
        }
        handler.postDelayed(this::tick, 1000);
    }

    @Override public void onBackPressed() {
        if (!onHost) showHost(); else super.onBackPressed();
    }

    @Override protected void onDestroy() {
        handler.removeCallbacksAndMessages(null);
        if (radio != null) radio.stop();
        if (server != null) server.destroy();
        super.onDestroy();
    }
}
