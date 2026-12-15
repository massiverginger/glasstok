import Foundation

/// CSS/JS, das in die TikTok-Webseite eingespritzt wird.
/// Die Klassennamen von TikTok ändern sich ab und zu – dann hier anpassen.
enum Inject {
    static func style(_ css: String, id: String) -> String {
        let esc = css
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "'", with: "\\'")
            .replacingOccurrences(of: "\n", with: " ")
        return "(function(){var s=document.getElementById('\(id)')||document.createElement('style');s.id='\(id)';s.textContent='\(esc)';(document.head||document.documentElement).appendChild(s);})();"
    }

    /// Liquid-Glass-Look für die TikTok-Seite selbst
    static let glassCSS = #"""
    :root{color-scheme:dark}
    html,body{background:#000!important}
    ::-webkit-scrollbar{display:none}

    /* TikToks eigene untere Leiste weg – die App hat ihre eigene Glas-Leiste */
    [class*="DivBottomNav"],[class*="BottomNavContainer"],[data-e2e="bottom-nav"]{display:none!important}

    /* Videos mit runden Ecken */
    video{border-radius:22px!important}
    [class*="DivVideoWrapper"],[class*="DivBasicPlayerWrapper"]{border-radius:22px!important;overflow:hidden!important}

    /* Like / Kommentar / Teilen / Merken als Glas-Kreise */
    [data-e2e="like-icon"],[data-e2e="comment-icon"],[data-e2e="share-icon"],
    [data-e2e="undefined-icon"],[data-e2e="favorite-icon"],
    [data-e2e="browse-like-icon"],[data-e2e="browse-comment-icon"],
    button[class*="ButtonActionItem"] > span:first-child{
      background:linear-gradient(135deg,rgba(255,255,255,.22),rgba(255,255,255,.06))!important;
      -webkit-backdrop-filter:blur(20px) saturate(190%)!important;backdrop-filter:blur(20px) saturate(190%)!important;
      border:1px solid rgba(255,255,255,.25)!important;border-radius:50%!important;
      box-shadow:inset 0 1px 0 rgba(255,255,255,.55),0 8px 24px rgba(0,0,0,.35)!important;
      transition:transform .35s cubic-bezier(.2,1.6,.4,1)!important}
    [data-e2e$="-icon"]:active{transform:scale(.88)!important}

    /* Kommentare, Teilen-Menü, Dialoge als Glas-Sheets */
    [class*="DivCommentContainer"],[class*="DivCommentListContainer"],[class*="DivShareContainer"],
    [class*="DivModalContainer"],[class*="DivDrawerContainer"],[role="dialog"]{
      background:rgba(22,22,28,.55)!important;
      -webkit-backdrop-filter:blur(34px) saturate(180%)!important;backdrop-filter:blur(34px) saturate(180%)!important;
      border:1px solid rgba(255,255,255,.14)!important;border-radius:30px!important;
      box-shadow:inset 0 1px 0 rgba(255,255,255,.35),0 20px 60px rgba(0,0,0,.5)!important}

    /* Suchfeld + Buttons */
    input[type="search"],[data-e2e="search-user-input"],form[class*="SearchInput"]{
      background:rgba(255,255,255,.12)!important;border:1px solid rgba(255,255,255,.2)!important;
      border-radius:999px!important;-webkit-backdrop-filter:blur(20px)!important;backdrop-filter:blur(20px)!important}
    button[class*="Button"][class*="Primary"],[data-e2e="follow-button"]{
      border-radius:999px!important;background:linear-gradient(90deg,#25f4ee,#fe2c55)!important;color:#000!important;border:0!important}

    /* Obere TikTok-Kopfzeile durchsichtig */
    [class*="DivHeaderWrapper"],[class*="DivTopNav"],header{
      background:transparent!important;-webkit-backdrop-filter:none!important;backdrop-filter:none!important}
    """#

    /// "In der App öffnen"-Banner ausblenden
    static let bannerCSS = #"""
    [class*="OpenApp"],[class*="openApp"],[class*="AppBanner"],[class*="DivDownloadApp"],
    [class*="DivGuideBanner"],[class*="DivSmartBanner"],[data-e2e*="open-app"],[data-e2e*="download-app"],
    [class*="DivLaunchApp"]{display:none!important}
    """#

    /// klickt "Nicht jetzt" / "Im Browser weiter" automatisch weg
    static let bannerJS = #"""
    (function(){
      var rx=/^(nicht jetzt|vielleicht später|später|weiter im browser|im browser (weiter|fortfahren|ansehen|bleiben)|not now|maybe later|continue (in|on|with) (the )?(browser|web))$/i;
      function sweep(){document.querySelectorAll('button,a,[role=button]').forEach(function(b){var t=(b.textContent||'').trim();if(t.length<40&&rx.test(t)){b.click()}})}
      var p=0;new MutationObserver(function(){if(p)return;p=1;setTimeout(function(){p=0;sweep()},400)}).observe(document.documentElement,{childList:true,subtree:true});
      sweep();
    })();
    """#
}
