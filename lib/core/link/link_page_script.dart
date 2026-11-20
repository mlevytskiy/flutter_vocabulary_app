/// The reader script the app runs on a web page it imports words from
/// (words-from-link L3, ADR-0004, AC-09).
///
/// It returns one JSON string and does no paragraph rules (those are Dart's,
/// `linkParagraphs` in link_rules.dart):
///
/// ```
/// { "title":  document.title,
///   "href":   location.href (the page's own address now, checked again by Dart),
///   "blocks": [ { "tag": "P" | "LI" | "BLOCKQUOTE" | "H1".."H6", "text": innerText } ] }
/// ```
///
/// The main element is `article`, else `main`, else the element whose own
/// `p` children hold the most text. Inside it the block elements are walked
/// in page order; a block is left out when it, or an element around it, is a
/// menu, the site's header (a `header` outside the main element or a banner;
/// an article's own header with its headline is kept), footer, aside, form,
/// caption or code, is `[hidden]` or `aria-hidden="true"`, is not displayed,
/// invisible, of zero size, placed off the page, wholly outside the visible
/// box of an element around it that hides its overflow (a collapsed "Read
/// more"), or fixed / sticky (consent and cookie overlays). A block
/// inside another kept block (an `li` in a `blockquote`) is read once, as
/// part of the outer one. Only the top document is read, never a frame
/// (ADR-0005).
const String linkPageScript = r'''
(function () {
  var out = { title: '', href: '', blocks: [] };
  try { out.href = String(location.href || ''); } catch (e) {}
  try { out.title = document.title || ''; } catch (e) {}
  try {
    var SKIP = { NAV: 1, FOOTER: 1, ASIDE: 1, FORM: 1, FIGCAPTION: 1, PRE: 1, CODE: 1,
                 SCRIPT: 1, STYLE: 1, NOSCRIPT: 1, TEMPLATE: 1, DIALOG: 1, BUTTON: 1, SELECT: 1 };
    var BLOCKS = 'p,li,blockquote,h1,h2,h3,h4,h5,h6';
    var body = document.body;
    if (!body) return JSON.stringify(out);

    function pick() {
      var a = document.querySelectorAll('article');
      if (a.length === 1) return a[0];
      if (a.length > 1) {
        var best = null, most = -1;
        for (var i = 0; i < a.length; i++) {
          var n = (a[i].innerText || '').length;
          if (n > most) { most = n; best = a[i]; }
        }
        return best;
      }
      var m = document.querySelector('main, [role="main"]');
      if (m) return m;
      var score = new Map(), top = body, topScore = 0;
      var ps = body.querySelectorAll('p');
      for (var j = 0; j < ps.length; j++) {
        var parent = ps[j].parentElement;
        if (!parent) continue;
        var s = (score.get(parent) || 0) + (ps[j].innerText || '').length;
        score.set(parent, s);
        if (s > topScore) { topScore = s; top = parent; }
      }
      return top;
    }

    var seen = new Map();
    var root = null;
    // A header is skipped when it lies outside the main element or is the
    // site's banner (role=banner); a header inside the article (its
    // headline) is kept.
    function siteHeader(e) {
      return !root.contains(e) || e.getAttribute('role') === 'banner';
    }
    // True when el (or anything around it up to the body) hides it or is
    // outside the main text.
    function dropped(el) {
      for (var e = el; e && e !== body && e !== document.documentElement; e = e.parentElement) {
        if (seen.has(e)) { if (seen.get(e)) return true; continue; }
        var drop = false;
        if (SKIP[e.tagName]) drop = true;
        else if (e.tagName === 'HEADER') drop = siteHeader(e);
        else if (e.getAttribute('role') === 'banner') drop = true;
        else if (e.hidden || e.getAttribute('aria-hidden') === 'true') drop = true;
        else if (e.getAttribute('role') === 'navigation' || e.getAttribute('role') === 'dialog' ||
                 e.getAttribute('aria-modal') === 'true') drop = true;
        else {
          var st = window.getComputedStyle(e);
          if (st.display === 'none' || st.visibility === 'hidden' || st.visibility === 'collapse' ||
              st.position === 'fixed' || st.position === 'sticky' || parseFloat(st.opacity) === 0) drop = true;
        }
        seen.set(e, drop);
        if (drop) return true;
      }
      return false;
    }

    // True when el lies wholly outside the visible box of an element around
    // it, up to the main element, that cuts its content (overflow hidden /
    // clip / auto): a collapsed "Read more" part or the unscrolled rest of a
    // box (AC-09). The body and anything around the main element are the
    // page's own scrolling, not a cut; the main element itself counts only
    // when it hides or clips (a scrolling main pane is the page).
    function clipped(el, r) {
      for (var e = el.parentElement; e && e !== body && e !== document.documentElement; e = e.parentElement) {
        var st = window.getComputedStyle(e);
        var hides = st.overflowX === 'hidden' || st.overflowX === 'clip' ||
                    st.overflowY === 'hidden' || st.overflowY === 'clip';
        var scrolls = st.overflowX === 'auto' || st.overflowY === 'auto';
        if (hides || (scrolls && e !== root)) {
          var b = e.getBoundingClientRect();
          if (r.bottom <= b.top || r.top >= b.bottom || r.right <= b.left || r.left >= b.right) return true;
        }
        if (e === root) break;
      }
      return false;
    }

    function offPage(el) {
      var r = el.getBoundingClientRect();
      if (r.width < 1 || r.height < 1) return true;
      var x = r.left + window.scrollX, y = r.top + window.scrollY;
      if (x + r.width <= 0 || y + r.height <= 0 || x >= document.documentElement.scrollWidth + 100) return true;
      return clipped(el, r);
    }

    root = pick();
    if (dropped(root) && root !== body) root = body;
    seen = new Map(); // the header rule depends on the root chosen
    var list = root.querySelectorAll(BLOCKS);
    var kept = new Set();
    for (var k = 0; k < list.length; k++) {
      var b = list[k];
      if (dropped(b) || offPage(b)) continue;
      var inner = false;
      for (var q = b.parentElement; q && q !== root.parentElement; q = q.parentElement) {
        if (kept.has(q)) { inner = true; break; }
      }
      if (inner) continue;
      var t = (b.innerText || '').trim();
      if (!t) continue;
      kept.add(b);
      out.blocks.push({ tag: b.tagName, text: t });
    }
  } catch (e) {}
  return JSON.stringify(out);
})();
''';
