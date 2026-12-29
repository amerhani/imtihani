// يربط الموقع بالهاتف: ملفات PDF والتنزيلات والطباعة والروابط الخارجية.
(function () {
  if (window.__amerShell) return;
  window.__amerShell = 1;
  var S = window.AmerShell;
  if (!S) return;
  var blobs = {};
  var origUrl = URL.createObjectURL;
  URL.createObjectURL = function (o) {
    var u = origUrl.apply(URL, arguments);
    try { if (o instanceof Blob) blobs[u] = o; } catch (e) {}
    return u;
  };
  function sendBlob(b, name, mode) {
    var r = new FileReader();
    r.onload = function () {
      var s = String(r.result), i = s.indexOf(',');
      S.file(s.substring(i + 1), b.type || '', name || '', mode);
    };
    r.readAsDataURL(b);
  }
  function handle(u, name, mode) {
    if (!u) return false;
    if (blobs[u]) { sendBlob(blobs[u], name, mode); return true; }
    if (/^data:/i.test(u)) {
      var m = u.match(/^data:([^;,]*)((?:;[^;,]*)*),(.*)$/i);
      if (!m) return false;
      var b64 = /;base64/i.test(m[2]) ? m[3] : btoa(unescape(decodeURIComponent(m[3])));
      S.file(b64, m[1] || '', name || '', mode);
      return true;
    }
    if (/^blob:/i.test(u)) {
      fetch(u).then(function (r) { return r.blob(); })
        .then(function (b) { sendBlob(b, name, mode); });
      return true;
    }
    return false;
  }
  function external(u) {
    try {
      var x = new URL(u, location.href);
      if (!/^https?:$/.test(x.protocol)) return true;
      return !S.inScope(x.href);
    } catch (e) { return false; }
  }
  function anchor(a) {
    var h = a.href || '';
    var name = a.getAttribute('download');
    if (/^(blob|data):/i.test(h)) {
      handle(h, name || '', name != null ? 'save' : 'print');
      return true;
    }
    if (h && external(h)) { S.open(h); return true; }
    return false;
  }
  var origClick = HTMLAnchorElement.prototype.click;
  HTMLAnchorElement.prototype.click = function () {
    if (anchor(this)) return;
    return origClick.apply(this, arguments);
  };
  document.addEventListener('click', function (e) {
    var a = e.target && e.target.closest ? e.target.closest('a[href]') : null;
    if (a && anchor(a)) { e.preventDefault(); e.stopImmediatePropagation(); }
  }, true);
  var dummy = { close: function () {}, focus: function () {}, print: function () {},
                closed: true, document: null, location: {} };
  var origOpen = window.open;
  window.open = function (u) {
    var s = u == null ? '' : String(u);
    if (handle(s, '', 'print')) return dummy;
    if (s && external(s)) { S.open(new URL(s, location.href).href); return dummy; }
    return origOpen.apply(window, arguments);
  };
  window.print = function () { S.printPage(); };
})();
