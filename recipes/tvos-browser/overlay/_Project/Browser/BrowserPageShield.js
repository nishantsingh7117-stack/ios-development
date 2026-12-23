(function () {
    'use strict';
    if (window.__browserPageShield) { return; }
    window.__browserPageShield = true;

    var adDomains = __BROWSER_AD_DOMAINS__;
    var adSelector = __BROWSER_AD_SELECTOR__;
    var adWords = /(^|[^a-z])(ads?|advert|advertisement|adblock|sponsor(ed)?|pop-?up|pop-?under|interstitial)([^a-z]|$)/i;
    var isTopFrame = window === window.top;

    function hostOf(value) {
        if (!value) { return ''; }
        try { return new URL(String(value), location.href).hostname.toLowerCase().replace(/\.$/, ''); } catch (error) { return ''; }
    }

    function isAdURL(value) {
        var host = hostOf(value);
        if (!host) { return false; }
        if (/^adservice\.google\./.test(host)) { return true; }
        for (var i = 0; i < adDomains.length; i++) {
            var domain = adDomains[i];
            if (host === domain || host.slice(-domain.length - 1) === '.' + domain) { return true; }
        }
        return false;
    }

    var originalOpen = window.open;
    window.open = function (url) {
        if (isAdURL(url)) { return null; }
        return originalOpen.apply(window, arguments);
    };

    document.addEventListener('click', function (event) {
        var link = event.target && event.target.closest ? event.target.closest('a[href]') : null;
        if (link && isAdURL(link.href)) {
            event.preventDefault();
            event.stopImmediatePropagation();
        }
    }, true);

    function addStyle() {
        if (document.getElementById('__browser-page-shield')) { return; }
        var parent = document.head || document.documentElement;
        if (!parent) { return; }
        var style = document.createElement('style');
        style.id = '__browser-page-shield';
        style.textContent = adSelector + '{display:none!important;}';
        parent.appendChild(style);
    }

    function elementLabel(element) {
        return [element.id, typeof element.className === 'string' ? element.className : '', element.getAttribute('aria-label') || ''].join(' ');
    }

    function coverage(element) {
        var rect = element.getBoundingClientRect();
        var width = Math.max(0, Math.min(rect.right, innerWidth) - Math.max(rect.left, 0));
        var height = Math.max(0, Math.min(rect.bottom, innerHeight) - Math.max(rect.top, 0));
        return innerWidth && innerHeight ? (width * height) / (innerWidth * innerHeight) : 0;
    }

    function hasAdFrame(element) {
        var frames = element.tagName === 'IFRAME' ? [element] : element.querySelectorAll('iframe');
        for (var i = 0; i < frames.length; i++) {
            if (isAdURL(frames[i].src)) { return true; }
        }
        return false;
    }

    function isInvisibleClickTrap(element, style) {
        if (coverage(element) < 0.9 || (parseInt(style.zIndex, 10) || 0) < 1000) { return false; }
        if ((element.innerText || '').trim().length > 0 || element.querySelector('video,img,canvas,svg,input,button')) { return false; }
        var background = style.backgroundColor;
        return parseFloat(style.opacity) < 0.05 || background === 'transparent' || /rgba\(.*,\s*0\)$/.test(background);
    }

    var unlocked = false;
    function unlockScrolling() {
        if (unlocked) { return; }
        unlocked = true;
        [document.documentElement, document.body].forEach(function (element) {
            if (element && getComputedStyle(element).overflow === 'hidden') {
                element.style.setProperty('overflow', 'auto', 'important');
            }
        });
    }

    function removeAdOverlay(element) {
        if (!element || element.nodeType !== 1 || element === document.body || element === document.documentElement) { return; }
        var tag = element.tagName;
        if ((tag === 'IFRAME' || tag === 'SCRIPT' || tag === 'IMG') && isAdURL(element.src)) {
            element.remove();
            return;
        }
        if (!isTopFrame) { return; }
        var style = getComputedStyle(element);
        if (style.position !== 'fixed' && style.position !== 'absolute') { return; }
        var covered = coverage(element);
        if (covered < 0.25) { return; }
        if (hasAdFrame(element) || adWords.test(elementLabel(element)) || isInvisibleClickTrap(element, style)) {
            element.remove();
            if (covered >= 0.6) { unlockScrolling(); }
        }
    }

    function sweep() {
        addStyle();
        var root = document.body;
        if (!root) { return; }
        var candidates = root.querySelectorAll(':scope > *, :scope > * > *, [style*="fixed"], [style*="z-index"], iframe, script[src], img[src]');
        for (var i = 0; i < candidates.length; i++) {
            removeAdOverlay(candidates[i]);
        }
    }

    var scheduled = false;
    function scheduleSweep() {
        if (scheduled) { return; }
        scheduled = true;
        setTimeout(function () { scheduled = false; sweep(); }, 300);
    }

    new MutationObserver(scheduleSweep).observe(document, { childList: true, subtree: true });
    document.addEventListener('DOMContentLoaded', sweep);
    window.addEventListener('load', sweep);
    addStyle();
})();
