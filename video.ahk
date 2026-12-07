; 07.12 (user): the latest video of the Samogub channel plays on Home (muted autoplay), so every player sees new videos.
; How:
; - the newest video id comes from the channel's public RSS feed (no API key, no account, nothing is sent about the player);
; - Edge WebView2 (built into Windows 10/11) shows the YouTube player as a child window over the Home panel;
;   lib\WebView2 = thqby/ahk2_lib (MIT) + Microsoft's WebView2Loader.dll (signed, from the Microsoft.Web.WebView2 package);
; - its own data folder (%LocalAppData%\ADBot\WebView2), never the player's Edge profile;
; - shown only on Home in the full skin while the bot is STOPPED and no card / pop-up is open; otherwise hidden and paused,
;   so it never takes the GPU from Roblox while the bot farms.
; If WebView2 or the feed is missing, Home just shows the panel with "Open the channel" - nothing else changes.
#Include lib\WebView2\WebView2.ahk

VID_FEED := "https://www.youtube.com/feeds/videos.xml?channel_id=UCVsYkFsYT1mPk0GPUnZfDpA"
VID_CHANNEL := "https://www.youtube.com/channel/UCVsYkFsYT1mPk0GPUnZfDpA?sub_confirmation=1"
vidCtl := 0, vidState := "", vidTitle := "", vidId := "", vidShown := -1, vidRect := ""
; 08.12 (user): this video plays on Home whatever the feed says (the update video with the raid code); "" = the newest from the feed
VID_PIN := "9or72ilPE4U", VID_PIN_TITLE := "Christmas Update 2026 - new raids + the code"

; Home panel rectangle in logical units (the same numbers PageHome uses)
VidBox() => [CX + CWD - 336, CY + 2 * 70 + 10 + 30, 336, 218]

VideoStart() {                                            ; called once after the window exists (not in shots mode)
    if IniRead(INI, "ui", "video", "1") = "0"           ; raid.ini [ui] video=0: no player (weak PCs); Home shows the panel only
        return
    SetTimer(VideoLoad, -1500)                            ; after the first frame, so the window opens at once
}

VideoLoad() {
    global vidState, vidTitle, vidId
    vidState := "loading"
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.SetTimeouts(3000, 3000, 5000, 5000)
        req.Open("GET", VID_FEED, false)
        req.Send()
        xml := req.ResponseText
        if !RegExMatch(xml, "s)<entry>.*?<yt:videoId>([\w-]{11})</yt:videoId>.*?<title>(.*?)</title>", &m)
            throw Error("no video in the feed")
        vidId := m[1], vidTitle := StrReplace(StrReplace(StrReplace(m[2], "&amp;", "&"), "&quot;", '"'), "&#39;", "'")
        if VID_PIN != "" && vidId != VID_PIN {                    ; the pinned video, its own title if the feed has it
            vidTitle := RegExMatch(xml, "s)<yt:videoId>" VID_PIN "</yt:videoId>.*?<title>(.*?)</title>", &m2) ? StrReplace(m2[1], "&amp;", "&") : VID_PIN_TITLE
            vidId := VID_PIN
        }
        dir := EnvGet("LOCALAPPDATA") "\ADBot\WebView2"
        DirCreate dir "\page"
        page := "<!doctype html><html><body style='margin:0;background:#0E0E10;overflow:hidden'>"
              . "<iframe id='v' style='position:absolute;inset:0;width:100%;height:100%;border:0' referrerpolicy='strict-origin-when-cross-origin'"
              . " src='https://www.youtube.com/embed/" vidId "?autoplay=1&mute=1&playsinline=1&rel=0&enablejsapi=1'"
              . " allow='autoplay; encrypted-media; picture-in-picture' allowfullscreen></iframe>"
              . "<script>function cmd(c){document.getElementById('v').contentWindow.postMessage(JSON.stringify({event:'command',func:c,args:''}),'*')}</script>"
              . "</body></html>"
        try FileDelete dir "\page\home.html"
        FileAppend page, dir "\page\home.html", "UTF-8"
        g.Opt("+0x02000000")                              ; WS_CLIPCHILDREN: the GDI+ frame does not paint over the video
        VideoReady(dir, WebView2.CreateControllerAsync(g.Hwnd, 0, dir).await2(15000))   ; waits in this timer thread; the UI keeps drawing
    } catch as e
        VideoFail(e)
}

VideoReady(dir, ctl) {
    global vidCtl, vidState
    vidCtl := ctl
    ctl.DefaultBackgroundColor := 0x100E0EFF              ; COREWEBVIEW2_COLOR bytes A,R,G,B (A lowest): opaque #0E0E10 while the page loads
    wv := ctl.CoreWebView2
    wv.SetVirtualHostNameToFolderMapping("adbot.local", dir "\page", 1)   ; https origin: YouTube's embed needs a referrer
    wv.Navigate("https://adbot.local/home.html")
    vidState := "ready"
    Log("video: " vidTitle)
    VideoSync()
    UiRender(true)
}

VideoFail(e := "") {
    global vidState
    vidState := "failed"
    try Log("video: not shown (" (IsObject(e) ? e.Message : e) ")")
}

; show / hide / move the player; called after every UiRender
VideoSync() {
    global vidShown, vidRect
    if !IsObject(vidCtl)
        return
    show := skin = "full" && curPage = "home" && !running && setupDone && (subDone || subClosed) && !wnShow && popOpen = ""
    if show {
        b := VidBox(), pad := 10
        r := WebView2.RECT()
        NumPut("int", Round((b[1] + pad) * UI_K), "int", Round((b[2] + pad + 26) * UI_K),
               "int", Round((b[1] + b[3] - pad) * UI_K), "int", Round((b[2] + b[4] - pad) * UI_K), r)
        key := NumGet(r, 0, "int64") "," NumGet(r, 8, "int64")
        if key != vidRect
            try vidCtl.Bounds := r, vidRect := key
    }
    if show = vidShown
        return
    vidShown := show
    try {
        vidCtl.IsVisible := show
        vidCtl.CoreWebView2.ExecuteScriptAsync(show ? "cmd('playVideo')" : "cmd('pauseVideo')")
    }
}

; the Home panel under the player: title + "Open the channel"; also what shots and players without WebView2 see
DrawVideoPanel() {
    b := VidBox()
    Glass(b[1], b[2], b[3], b[4])
    Tx(vidTitle != "" ? vidTitle : "Latest on the Samogub channel", "ui", 12, 1, C.text, b[1] + 12, b[2] + 8, b[3] - 24, 18)
    if vidState != "ready" {
        FillRR(b[1] + 10, b[2] + 36, b[3] - 20, b[4] - 46, 10, C.field)
        Tx(Chr(0xE768), "icon", 30, 0, C.hi, b[1], b[2] + 36, b[3], b[4] - 78, 1)
        Btn(b[1] + (b[3] - 200) // 2, b[2] + b[4] - 58, 200, 36, "Open the channel", "vid_open", VideoOpen, false, Chr(0xE8A7))
    }
}

VideoOpen(*) {
    OpenWeb(vidId != "" ? "https://www.youtube.com/watch?v=" vidId : VID_CHANNEL)   ; 08.12: the bot steps behind the browser
}
