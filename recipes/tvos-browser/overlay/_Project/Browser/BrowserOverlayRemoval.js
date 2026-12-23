(function () {
    'use strict';
    var removed = 0;
    function coverage(element) {
        var rect = element.getBoundingClientRect();
        var width = Math.max(0, Math.min(rect.right, innerWidth) - Math.max(rect.left, 0));
        var height = Math.max(0, Math.min(rect.bottom, innerHeight) - Math.max(rect.top, 0));
        return innerWidth && innerHeight ? (width * height) / (innerWidth * innerHeight) : 0;
    }
    function hasPlayingVideo(element) {
        var videos = element.tagName === 'VIDEO' ? [element] : element.querySelectorAll('video');
        for (var i = 0; i < videos.length; i++) {
            if (!videos[i].paused && videos[i].duration > 60) { return true; }
        }
        return false;
    }
    var root = document.body;
    if (!root) { return 0; }
    var elements = root.querySelectorAll('*');
    for (var i = 0; i < elements.length; i++) {
        var element = elements[i];
        if (!element.isConnected) { continue; }
        var style = getComputedStyle(element);
        var zIndex = parseInt(style.zIndex, 10) || 0;
        var floating = style.position === 'fixed' || style.position === 'sticky' ||
            (style.position === 'absolute' && zIndex >= 1000);
        var isDialog = element.tagName === 'DIALOG' && element.open;
        if ((isDialog || (floating && (coverage(element) >= 0.1 || zIndex >= 1000))) && !hasPlayingVideo(element)) {
            element.remove();
            removed++;
        }
    }
    [document.documentElement, root].forEach(function (element) {
        element.style.setProperty('overflow', 'auto', 'important');
        if (getComputedStyle(element).position === 'fixed') {
            element.style.setProperty('position', 'static', 'important');
        }
    });
    for (var j = 0; j < root.children.length; j++) {
        var child = root.children[j];
        var childStyle = getComputedStyle(child);
        if (childStyle.filter !== 'none') { child.style.setProperty('filter', 'none', 'important'); }
        if (childStyle.pointerEvents === 'none') { child.style.setProperty('pointer-events', 'auto', 'important'); }
    }
    return removed;
})();
