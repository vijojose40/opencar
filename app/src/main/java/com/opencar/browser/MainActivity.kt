package com.opencar.browser

import android.content.Intent
import android.graphics.Color
import android.net.Uri
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.webkit.CookieManager
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import androidx.appcompat.app.AppCompatActivity
import org.json.JSONArray
import org.json.JSONObject
import java.net.URL

private const val BG = 0xFF111318.toInt()
private const val PANEL = 0xFF1C2028.toInt()
private const val ACCENT = 0xFFB8F36B.toInt()
private const val PREFS = "opencar"
private const val HOME = "https://www.google.com"

data class BrowserTab(val web: WebView, val privateMode: Boolean)

class MainActivity : AppCompatActivity() {
    private lateinit var root: LinearLayout
    private lateinit var address: EditText
    private lateinit var pageHost: FrameLayoutCompat
    private val tabs = mutableListOf<BrowserTab>()
    private var active = 0
    private var desktop = false
    private var privateMode = false
    private val history get() = getSharedPreferences(PREFS, MODE_PRIVATE).getStringSet("history", emptySet())!!.toMutableSet()
    private val bookmarks get() = getSharedPreferences(PREFS, MODE_PRIVATE).getStringSet("bookmarks", emptySet())!!.toMutableSet()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = BG; window.navigationBarColor = BG
        buildShell()
        addTab(HOME)
    }

    private fun buildShell() {
        root = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setBackgroundColor(BG); setPadding(12, 8, 12, 8) }
        val head = LinearLayout(this).apply { gravity = Gravity.CENTER_VERTICAL }
        head.addView(label("OPEN", 20, ACCENT), LinearLayout.LayoutParams(0, -2, 1f))
        head.addView(action("Tabs · 1") { showTabs() })
        head.addView(action("⋮") { showMenu() })
        root.addView(head)
        val row = LinearLayout(this).apply { gravity = Gravity.CENTER_VERTICAL; setPadding(0, 8, 0, 8) }
        row.addView(action("‹") { if (current().web.canGoBack()) current().web.goBack() })
        row.addView(action("›") { if (current().web.canGoForward()) current().web.goForward() })
        address = EditText(this).apply {
            isSingleLine = true; textSize = 14f; setTextColor(Color.WHITE); setHintTextColor(0xFF959BA7.toInt()); hint = "Search or enter address"
            setPadding(12, 0, 8, 0); setBackgroundColor(PANEL); imeOptions = android.view.inputmethod.EditorInfo.IME_ACTION_GO
            setOnEditorActionListener { _, _, _ -> navigate(text.toString()); true }
        }
        row.addView(address, LinearLayout.LayoutParams(0, 44, 1f))
        row.addView(action("↻") { current().web.reload() })
        row.addView(action("⌂") { navigate(HOME) })
        root.addView(row)
        pageHost = FrameLayoutCompat(this)
        root.addView(pageHost, LinearLayout.LayoutParams(-1, 0, 1f))
        val bottom = LinearLayout(this).apply { gravity = Gravity.CENTER; setPadding(0, 8, 0, 0) }
        bottom.addView(action("＋ Tab") { addTab(HOME) }); bottom.addView(action("☆ Save") { saveBookmark() })
        bottom.addView(action("▶ Media") { openMediaPrompt() }); bottom.addView(action("Private") { togglePrivate() })
        root.addView(bottom)
        setContentView(root)
    }

    private fun current() = tabs[active]
    private fun addTab(url: String, isPrivate: Boolean = privateMode) {
        val web = WebView(this).apply {
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = !isPrivate
            settings.mediaPlaybackRequiresUserGesture = true
            settings.setSupportMultipleWindows(false)
            val mobileAgent = settings.userAgentString
            settings.userAgentString = if (desktop) "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/120 Safari/537.36" else mobileAgent
            if (isPrivate) { settings.cacheMode = android.webkit.WebSettings.LOAD_NO_CACHE; CookieManager.getInstance().setAcceptCookie(false) }
            webViewClient = object : WebViewClient() {
                override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean = false
                override fun onPageFinished(view: WebView, url: String) {
                    if (!isPrivate && url.startsWith("http")) { history.add(url); getSharedPreferences(PREFS, MODE_PRIVATE).edit().putStringSet("history", history).apply() }
                    if (tabs.getOrNull(active)?.web === view) address.setText(url)
                }
                override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): android.webkit.WebResourceResponse? {
                    val host = request.url.host.orEmpty().lowercase()
                    val blocked = listOf("doubleclick.net", "googlesyndication.com", "adservice.google.com", "adnxs.com", "ads-twitter.com").any { host == it || host.endsWith(".$it") }
                    return if (blocked) android.webkit.WebResourceResponse("text/plain", "utf-8", 204, "Blocked", emptyMap(), java.io.ByteArrayInputStream(ByteArray(0))) else null
                }
            }
            webChromeClient = object : WebChromeClient() {
                private var custom: View? = null
                override fun onShowCustomView(view: View, callback: CustomViewCallback) {
                    custom = view; pageHost.addView(view, ViewGroup.LayoutParams(-1, -1)); window.addFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN)
                }
                override fun onHideCustomView() { custom?.let { pageHost.removeView(it) }; custom = null; window.clearFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN) }
            }
        }
        tabs.add(BrowserTab(web, isPrivate)); active = tabs.lastIndex
        pageHost.removeAllViews(); pageHost.addView(web, ViewGroup.LayoutParams(-1, -1)); web.loadUrl(url); refreshTabButton()
    }

    private fun navigate(raw: String) {
        val text = raw.trim(); if (text.isEmpty()) return
        val target = AddressResolver.resolve(text)
        current().web.loadUrl(target); address.clearFocus()
    }

    private fun showTabs() {
        val labels = tabs.mapIndexed { i, t -> "${if (i == active) "● " else ""}${t.web.title ?: t.web.url ?: "New tab"}" }.toMutableList()
        labels.add("＋ New tab")
        androidx.appcompat.app.AlertDialog.Builder(this).setTitle("OpenCar · ${tabs.size} tabs").setItems(labels.toTypedArray()) { _, which -> if (which == tabs.size) addTab(HOME) else { active = which; pageHost.removeAllViews(); pageHost.addView(current().web, ViewGroup.LayoutParams(-1, -1)); current().web.onResume(); address.setText(current().web.url); refreshTabButton() } }.show()
    }

    private fun showMenu() {
        val choices = arrayOf("Bookmarks", "History", if (desktop) "Use mobile site" else "Request desktop site", "Open in Brave", "Clear browsing data")
        androidx.appcompat.app.AlertDialog.Builder(this).setTitle("OpenCar").setItems(choices) { _, index -> when (index) {
            0 -> showSaved("Bookmarks", bookmarks)
            1 -> showSaved("History", history)
            2 -> { desktop = !desktop; tabs.forEach { it.web.settings.userAgentString = if (desktop) "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/120 Safari/537.36" else WebView(this).settings.userAgentString; it.web.reload() } }
            3 -> { val i = Intent(Intent.ACTION_VIEW, Uri.parse(current().web.url)); i.setPackage("com.brave.browser"); try { startActivity(i) } catch (_: Exception) { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(current().web.url))) } }
            4 -> { getSharedPreferences(PREFS, MODE_PRIVATE).edit().clear().apply(); tabs.forEach { it.web.clearHistory(); it.web.clearCache(true) }; Toast.makeText(this, "Browsing data cleared", Toast.LENGTH_SHORT).show() }
        } }.show()
    }

    private fun showSaved(title: String, values: Set<String>) {
        val list = values.toList().sortedDescending()
        androidx.appcompat.app.AlertDialog.Builder(this).setTitle(title).setItems(list.toTypedArray()) { _, i -> navigate(list[i]) }.setNegativeButton("Close", null).show()
    }

    private fun saveBookmark() {
        val url = current().web.url ?: return; val saved = bookmarks; if (!saved.add(url)) saved.remove(url)
        getSharedPreferences(PREFS, MODE_PRIVATE).edit().putStringSet("bookmarks", saved).apply(); Toast.makeText(this, if (saved.contains(url)) "Bookmark saved" else "Bookmark removed", Toast.LENGTH_SHORT).show()
    }

    private fun togglePrivate() {
        privateMode = !privateMode
        if (privateMode) { Toast.makeText(this, "Private tab opened", Toast.LENGTH_SHORT).show(); addTab("about:blank", true) }
        else { Toast.makeText(this, "Private mode off", Toast.LENGTH_SHORT).show(); addTab(HOME, false) }
    }

    private fun openMediaPrompt() {
        val input = EditText(this).apply { hint = "https://… .mp4 or .m3u8"; setTextColor(Color.WHITE); setHintTextColor(0xFF999999.toInt()) }
        androidx.appcompat.app.AlertDialog.Builder(this).setTitle("Play video").setMessage("Choose a network MP4 or HLS stream. Use Browse for a local video.").setView(input)
            .setPositiveButton("Play URL") { _, _ -> val value = input.text.toString().trim(); if (value.startsWith("https://") || value.startsWith("http://")) startActivity(Intent(this, PlayerActivity::class.java).putExtra("url", value)) }
            .setNeutralButton("Browse local") { _, _ -> startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).setType("video/*").addCategory(Intent.CATEGORY_OPENABLE), 44) }.setNegativeButton("Cancel", null).show()
    }

    @Deprecated("Activity result compatibility")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) { super.onActivityResult(requestCode, resultCode, data); if (requestCode == 44 && resultCode == RESULT_OK) data?.data?.let { startActivity(Intent(this, PlayerActivity::class.java).setData(it)) } }

    private fun refreshTabButton() { (root.getChildAt(0) as LinearLayout).getChildAt(1).let { (it as Button).text = "Tabs · ${tabs.size}" } }
    private fun label(text: String, size: Int, color: Int) = TextView(this).apply { this.text = text; textSize = size.toFloat(); setTextColor(color); setTypeface(null, android.graphics.Typeface.BOLD) }
    private fun action(text: String, click: () -> Unit) = Button(this).apply { this.text = text; textSize = 11f; isAllCaps = false; setTextColor(if (text.contains("OPEN")) ACCENT else Color.WHITE); setBackgroundTintList(android.content.res.ColorStateList.valueOf(PANEL)); setPadding(6, 0, 6, 0); setOnClickListener { click() } }
}

class FrameLayoutCompat(context: android.content.Context) : android.widget.FrameLayout(context)



