package iq.amerhani.shell;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.app.AlertDialog;
import android.content.ActivityNotFoundException;
import android.content.ClipData;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.CancellationSignal;
import android.os.Handler;
import android.os.Looper;
import android.os.ParcelFileDescriptor;
import android.print.PageRange;
import android.print.PrintAttributes;
import android.print.PrintDocumentAdapter;
import android.print.PrintDocumentInfo;
import android.print.PrintManager;
import android.provider.MediaStore;
import android.util.Base64;
import android.util.Log;
import android.view.View;
import android.view.Window;
import android.webkit.CookieManager;
import android.webkit.DownloadListener;
import android.webkit.JavascriptInterface;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.webkit.MimeTypeMap;
import android.widget.Toast;

import androidx.core.content.FileProvider;
import androidx.webkit.WebViewCompat;
import androidx.webkit.WebViewFeature;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.util.Collections;
import java.util.Map;
import java.util.Set;

/**
 * يفتح موقع التطبيق بشاشة كاملة. أي تحديث للموقع يصل وحده بدون نسخة جديدة.
 *
 * من ثبّت هذه النسخة فوق التطبيق القديم لا يفقد بياناته المحفوظة على الهاتف:
 * في أول فتح تُنقل من ملف التطبيق القديم (FlutterSharedPreferences) إلى
 * تخزين الموقع (localStorage) بنفس الأسماء التي يقرأها الموقع.
 */
public class ShellActivity extends Activity {
    private static final String TAG = "shell";
    private static final int PICK = 41;
    private static final String LIST = "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu";
    private static final String DOUBLE = "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBEb3VibGUu";
    private static final String BIGINT = "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBCaWdJbnRlZ2Vy";

    private WebView web;
    private ValueCallback<Uri[]> pending;
    private Uri cameraUri;
    private String script;
    private final Handler main = new Handler(Looper.getMainLooper());

    @SuppressLint("SetJavaScriptEnabled")
    @Override
    protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        Window w = getWindow();
        int bar = Color.parseColor(BuildConfig.BAR_COLOR);
        w.setStatusBarColor(bar);
        w.setNavigationBarColor(bar);
        if (Build.VERSION.SDK_INT >= 23 && isLight(bar)) {
            w.getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR);
        }

        web = new WebView(this);
        web.setBackgroundColor(Color.WHITE);
        setContentView(web);

        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setDatabaseEnabled(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        s.setJavaScriptCanOpenWindowsAutomatically(true);
        s.setSupportMultipleWindows(false);
        s.setAllowFileAccess(false);
        s.setAllowContentAccess(true);
        s.setLoadWithOverviewMode(true);
        s.setUseWideViewPort(true);
        s.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        s.setCacheMode(WebSettings.LOAD_DEFAULT);
        CookieManager.getInstance().setAcceptCookie(true);
        CookieManager.getInstance().setAcceptThirdPartyCookies(web, true);

        script = asset("shell.js");
        web.addJavascriptInterface(new Bridge(), "AmerShell");
        if (WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT)) {
            WebViewCompat.addDocumentStartJavaScript(web, script, Collections.singleton("*"));
        }
        web.setWebViewClient(new Client());
        web.setWebChromeClient(new Chrome());
        web.setDownloadListener(new DownloadListener() {
            @Override
            public void onDownloadStart(String url, String ua, String cd, String mime, long len) {
                if (url.startsWith("http")) openOutside(url);
            }
        });

        if (saved != null) {
            web.restoreState(saved);
        } else {
            start();
        }
    }

    /** أول فتح: ينقل البيانات القديمة ثم يفتح الموقع. بعدها يفتح الموقع مباشرة. */
    private void start() {
        SharedPreferences shell = getSharedPreferences("shell", MODE_PRIVATE);
        if (!shell.getBoolean("moved", false)) {
            String data = oldData();
            if (data == null) {
                shell.edit().putBoolean("moved", true).apply();
            } else {
                String page = "<!doctype html><meta charset=utf-8><body><script>"
                        + "(function(){var d=" + data + ",n=0;try{for(var k in d){"
                        + "if(localStorage.getItem(k)===null){localStorage.setItem(k,d[k]);n++;}}"
                        + "AmerShell.moved(n);}catch(e){AmerShell.failed(String(e));}"
                        + "location.replace(" + JSONObject.quote(BuildConfig.START_URL) + ");})();"
                        + "</script></body>";
                web.loadDataWithBaseURL(BuildConfig.START_URL, page, "text/html", "utf-8", null);
                return;
            }
        }
        web.loadUrl(BuildConfig.START_URL);
    }

    /** البيانات المحفوظة في التطبيق القديم، بالصيغة التي يقرأها الموقع. */
    private String oldData() {
        try {
            Map<String, ?> all = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE).getAll();
            if (all.isEmpty()) return null;
            JSONObject out = new JSONObject();
            for (Map.Entry<String, ?> e : all.entrySet()) {
                String v = encode(e.getValue());
                if (v != null) out.put(e.getKey(), v);
            }
            if (out.length() == 0) return null;
            // يمنع إغلاق وسم السكربت داخل النص.
            return out.toString().replace("</", "<\\/");
        } catch (Exception err) {
            Log.w(TAG, "old data not read", err);
            return null;
        }
    }

    private static String encode(Object v) throws Exception {
        if (v instanceof String) {
            String s = (String) v;
            if (s.startsWith(LIST + "!")) return new JSONArray(s.substring(LIST.length() + 1)).toString();
            if (s.startsWith(LIST)) return null; // صيغة قديمة جداً لا يقرأها الموقع
            if (s.startsWith(DOUBLE)) return s.substring(DOUBLE.length());
            if (s.startsWith(BIGINT)) return s.substring(BIGINT.length());
            return JSONObject.quote(s);
        }
        if (v instanceof Boolean || v instanceof Integer || v instanceof Long) return String.valueOf(v);
        if (v instanceof Float || v instanceof Double) return String.valueOf(v);
        if (v instanceof Set) {
            JSONArray a = new JSONArray();
            for (Object o : (Set<?>) v) a.put(String.valueOf(o));
            return a.toString();
        }
        return null;
    }

    private boolean inScope(String url) {
        return url.startsWith(BuildConfig.SCOPE);
    }

    private void openOutside(String url) {
        try {
            Intent i = Intent.parseUri(url, Intent.URI_INTENT_SCHEME);
            if (!url.startsWith("intent:")) i = new Intent(Intent.ACTION_VIEW, Uri.parse(url));
            i.addCategory(Intent.CATEGORY_BROWSABLE);
            i.setComponent(null);
            i.setSelector(null);
            startActivity(i);
        } catch (Exception e) {
            Toast.makeText(this, "تعذّر فتح الرابط", Toast.LENGTH_SHORT).show();
        }
    }

    private class Client extends WebViewClient {
        @Override
        public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest req) {
            String url = req.getUrl().toString();
            if (url.startsWith("blob:") || url.startsWith("data:") || url.startsWith("about:")) return false;
            if (inScope(url)) return false;
            openOutside(url);
            return true;
        }

        @Override
        public void onPageFinished(WebView view, String url) {
            Log.i(TAG, "page finished " + url + " title=" + view.getTitle());
            if (inScope(url)) checkStarted(url);
            if (!WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT)) {
                view.evaluateJavascript(script, null);
            }
        }

        @Override
        public void onReceivedError(WebView view, WebResourceRequest req, WebResourceError err) {
            if (!req.isForMainFrame()) return;
            Log.w(TAG, "page error " + err.getErrorCode() + " " + err.getDescription());
            String page = "<!doctype html><html dir=rtl><meta charset=utf-8>"
                    + "<meta name=viewport content='width=device-width,initial-scale=1'>"
                    + "<body style='font-family:sans-serif;text-align:center;padding:80px 24px;color:#333'>"
                    + "<h2>لا يوجد اتصال بالإنترنت</h2><p>تأكد من الاتصال ثم اضغط إعادة المحاولة.</p>"
                    + "<button style='font-size:18px;padding:12px 28px;border-radius:10px;border:0;"
                    + "background:#1565c0;color:#fff' onclick='AmerShell.retry()'>إعادة المحاولة</button>"
                    + "</body></html>";
            view.loadDataWithBaseURL(null, page, "text/html", "utf-8", null);
        }
    }

    private boolean warned;

    /**
     * الموقع يحتاج نسخة حديثة من «Android System WebView». إذا الهاتف قديم وما
     * اشتغل الموقع خلال 25 ثانية، نطلب تحديثها بدل ما تبقى الشاشة بيضاء.
     */
    private void checkStarted(final String url) {
        main.postDelayed(new Runnable() {
            public void run() {
                if (warned || isFinishing() || !url.equals(web.getUrl())) return;
                web.evaluateJavascript(
                        "!!document.querySelector('flutter-view,flt-glass-pane,flt-scene-host')",
                        new ValueCallback<String>() {
                            public void onReceiveValue(String ok) {
                                if ("true".equals(ok) || warned || isFinishing()) return;
                                warned = true;
                                Log.w(TAG, "site did not start; webview " + webViewVersion());
                                askUpdate();
                            }
                        });
            }
        }, 25000);
    }

    private String webViewVersion() {
        try {
            android.content.pm.PackageInfo p = WebViewCompat.getCurrentWebViewPackage(this);
            return p == null ? "?" : p.packageName + " " + p.versionName;
        } catch (Exception e) {
            return "?";
        }
    }

    private void askUpdate() {
        new AlertDialog.Builder(this)
                .setTitle("يحتاج تحديث")
                .setMessage("حتى يشتغل التطبيق، حدّث «Android System WebView» من متجر Play، ثم ارجع واضغط إعادة المحاولة.")
                .setPositiveButton("تحديث", (d, w) -> {
                    android.content.pm.PackageInfo p = WebViewCompat.getCurrentWebViewPackage(this);
                    String id = p == null ? "com.google.android.webview" : p.packageName;
                    try {
                        startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=" + id)));
                    } catch (ActivityNotFoundException e) {
                        openOutside("https://play.google.com/store/apps/details?id=" + id);
                    }
                    warned = false;
                })
                .setNegativeButton("إعادة المحاولة", (d, w) -> {
                    warned = false;
                    web.reload();
                })
                .show();
    }

    private class Chrome extends WebChromeClient {
        @Override
        public boolean onShowFileChooser(WebView view, ValueCallback<Uri[]> callback,
                                         FileChooserParams params) {
            if (pending != null) pending.onReceiveValue(null);
            pending = callback;
            Intent pick = params.createIntent();
            pick.addCategory(Intent.CATEGORY_OPENABLE);
            if (params.getMode() == FileChooserParams.MODE_OPEN_MULTIPLE) {
                pick.putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true);
            }
            Intent chooser = Intent.createChooser(pick, "اختر ملفاً");
            boolean images = false;
            for (String t : params.getAcceptTypes()) {
                if (t == null || t.isEmpty() || t.startsWith("image")) images = true;
            }
            cameraUri = null;
            if (images) {
                try {
                    File dir = new File(getCacheDir(), "shared");
                    dir.mkdirs();
                    File f = new File(dir, "camera-" + System.currentTimeMillis() + ".jpg");
                    cameraUri = FileProvider.getUriForFile(ShellActivity.this, getPackageName() + ".files", f);
                    Intent cam = new Intent(MediaStore.ACTION_IMAGE_CAPTURE);
                    cam.putExtra(MediaStore.EXTRA_OUTPUT, cameraUri);
                    cam.addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION | Intent.FLAG_GRANT_READ_URI_PERMISSION);
                    cam.setClipData(ClipData.newRawUri("", cameraUri));
                    chooser.putExtra(Intent.EXTRA_INITIAL_INTENTS, new Intent[]{cam});
                } catch (Exception e) {
                    cameraUri = null;
                }
            }
            try {
                startActivityForResult(chooser, PICK);
            } catch (ActivityNotFoundException e) {
                pending = null;
                return false;
            }
            return true;
        }
    }

    @Override
    protected void onActivityResult(int code, int result, Intent data) {
        if (code != PICK || pending == null) {
            super.onActivityResult(code, result, data);
            return;
        }
        Uri[] uris = null;
        if (result == RESULT_OK) {
            if (data != null && data.getClipData() != null && data.getData() == null) {
                ClipData c = data.getClipData();
                uris = new Uri[c.getItemCount()];
                for (int i = 0; i < c.getItemCount(); i++) uris[i] = c.getItemAt(i).getUri();
            } else if (data != null && data.getData() != null) {
                uris = new Uri[]{data.getData()};
            } else if (cameraUri != null) {
                uris = new Uri[]{cameraUri};
            }
        }
        pending.onReceiveValue(uris);
        pending = null;
    }

    /** ما يستدعيه الموقع من داخل الصفحة. */
    private class Bridge {
        @JavascriptInterface
        public boolean inScope(String url) {
            return ShellActivity.this.inScope(url);
        }

        @JavascriptInterface
        public void open(final String url) {
            main.post(new Runnable() { public void run() { openOutside(url); } });
        }

        @JavascriptInterface
        public void moved(int count) {
            Log.i(TAG, "moved " + count + " saved items from the old app");
            getSharedPreferences("shell", MODE_PRIVATE).edit().putBoolean("moved", true).commit();
        }

        @JavascriptInterface
        public void failed(String why) {
            Log.w(TAG, "moving old data failed: " + why);
        }

        @JavascriptInterface
        public void retry() {
            main.post(new Runnable() { public void run() { web.loadUrl(BuildConfig.START_URL); } });
        }

        @JavascriptInterface
        public void printPage() {
            main.post(new Runnable() {
                public void run() {
                    PrintManager pm = (PrintManager) getSystemService(Context.PRINT_SERVICE);
                    pm.print(getString(R.string.app_name),
                            web.createPrintDocumentAdapter(getString(R.string.app_name)),
                            new PrintAttributes.Builder().build());
                }
            });
        }

        @JavascriptInterface
        public void file(String b64, String mime, String name, final String mode) {
            try {
                byte[] bytes = Base64.decode(b64, Base64.DEFAULT);
                if (mime == null || mime.isEmpty()) mime = "application/octet-stream";
                if (name == null || name.isEmpty()) {
                    String ext = MimeTypeMap.getSingleton().getExtensionFromMimeType(mime);
                    name = getString(R.string.app_name) + (ext == null ? "" : "." + ext);
                }
                name = name.replaceAll("[\\\\/:*?\"<>|]", "_");
                File dir = new File(getCacheDir(), "shared");
                dir.mkdirs();
                final File f = new File(dir, name);
                try (OutputStream o = new FileOutputStream(f)) { o.write(bytes); }
                final String type = mime;
                main.post(new Runnable() { public void run() { offer(f, type, mode); } });
            } catch (Exception e) {
                Log.w(TAG, "file not saved", e);
            }
        }
    }

    /** ملف من الموقع: طباعة، أو مشاركة (حفظ في الملفات أو إرسال)، أو فتح. */
    private void offer(final File f, final String mime, String mode) {
        final boolean pdf = mime.contains("pdf") || f.getName().toLowerCase().endsWith(".pdf");
        if (pdf && "print".equals(mode)) {
            printPdf(f);
            return;
        }
        final java.util.List<String> labels = new java.util.ArrayList<>();
        labels.add("مشاركة أو حفظ");
        labels.add("فتح");
        if (pdf) labels.add("طباعة");
        new AlertDialog.Builder(this)
                .setTitle(f.getName())
                .setItems(labels.toArray(new String[0]), (d, which) -> {
                    Uri uri = FileProvider.getUriForFile(this, getPackageName() + ".files", f);
                    try {
                        if (which == 0) {
                            Intent send = new Intent(Intent.ACTION_SEND);
                            send.setType(mime);
                            send.putExtra(Intent.EXTRA_STREAM, uri);
                            send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                            startActivity(Intent.createChooser(send, f.getName()));
                        } else if (which == 1) {
                            Intent view = new Intent(Intent.ACTION_VIEW);
                            view.setDataAndType(uri, mime);
                            view.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                            startActivity(view);
                        } else {
                            printPdf(f);
                        }
                    } catch (ActivityNotFoundException e) {
                        Toast.makeText(this, "لا يوجد تطبيق يفتح هذا الملف", Toast.LENGTH_LONG).show();
                    }
                })
                .show();
    }

    private void printPdf(final File f) {
        PrintManager pm = (PrintManager) getSystemService(Context.PRINT_SERVICE);
        pm.print(f.getName(), new PrintDocumentAdapter() {
            @Override
            public void onLayout(PrintAttributes old, PrintAttributes now, CancellationSignal cancel,
                                 LayoutResultCallback cb, Bundle extras) {
                if (cancel.isCanceled()) { cb.onLayoutCancelled(); return; }
                cb.onLayoutFinished(new PrintDocumentInfo.Builder(f.getName())
                        .setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT).build(), true);
            }

            @Override
            public void onWrite(PageRange[] pages, ParcelFileDescriptor dest, CancellationSignal cancel,
                                WriteResultCallback cb) {
                try (InputStream in = new FileInputStream(f);
                     OutputStream out = new FileOutputStream(dest.getFileDescriptor())) {
                    byte[] buf = new byte[16384];
                    int n;
                    while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
                    cb.onWriteFinished(new PageRange[]{PageRange.ALL_PAGES});
                } catch (IOException e) {
                    cb.onWriteFailed(e.getMessage());
                }
            }
        }, null);
    }

    private String asset(String name) {
        try (InputStream in = getAssets().open(name)) {
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] buf = new byte[8192];
            int n;
            while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
            return out.toString(StandardCharsets.UTF_8.name());
        } catch (IOException e) {
            return "";
        }
    }

    private static boolean isLight(int c) {
        return (Color.red(c) * 299 + Color.green(c) * 587 + Color.blue(c) * 114) / 1000 > 160;
    }

    @Override
    public void onBackPressed() {
        if (web.canGoBack()) web.goBack();
        else super.onBackPressed();
    }

    @Override
    protected void onSaveInstanceState(Bundle out) {
        super.onSaveInstanceState(out);
        web.saveState(out);
    }

    @Override
    protected void onResume() {
        super.onResume();
        web.onResume();
    }

    @Override
    protected void onPause() {
        web.onPause();
        CookieManager.getInstance().flush();
        super.onPause();
    }
}
