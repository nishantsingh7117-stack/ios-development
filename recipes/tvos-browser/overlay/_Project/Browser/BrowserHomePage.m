#import "BrowserHomePage.h"

#import <objc/message.h>
#import <objc/runtime.h>

#import "BrowserContentBlocker.h"

NSString * const BrowserHomePageURLString = @"browser://home";

static NSString * const kFavoritesDefaultsKey = @"FAVORITES";
static NSString * const kSeededDefaultsKey = @"BrowserHomeBookmarksSeeded";
static NSString * const kSeededURLsDefaultsKey = @"BrowserHomeSeededBookmarkURLs";

@implementation BrowserHomePage

+ (void)load {
    // WebKit expects the handler to adopt WKURLSchemeHandler, which the tvOS SDK cannot declare.
    Protocol *protocol = objc_getProtocol("WKURLSchemeHandler");
    if (protocol != NULL) {
        class_addProtocol(self, protocol);
    }
}

+ (instancetype)sharedHandler {
    static BrowserHomePage *handler;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        handler = [BrowserHomePage new];
    });
    return handler;
}

+ (BOOL)isBrowserURL:(NSURL *)URL {
    return [URL.scheme.lowercaseString isEqualToString:@"browser"];
}

+ (BOOL)isHomePageURL:(NSURL *)URL {
    return [self isBrowserURL:URL] && [URL.host.lowercaseString isEqualToString:@"home"];
}

#pragma mark - Bookmarks

+ (NSArray<NSArray<NSString *> *> *)bookmarks {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSMutableArray *stored = [[defaults arrayForKey:kFavoritesDefaultsKey] mutableCopy] ?: [NSMutableArray array];
    NSArray *defaultsList = @[
        @[@"https://example.com/", @"Example"],
        @[@"https://www.wikipedia.org/", @"Wikipedia"],
        @[@"https://www.xbox.com/play", @"Xbox Cloud Gaming"],
        @[@"https://www.youtube.com/", @"YouTube"],
        @[@"https://www.google.com/", @"Google"],
    ];
    // Each default is added once, so new defaults appear after updates but deleted ones stay deleted.
    NSMutableArray *seeded = [[defaults arrayForKey:kSeededURLsDefaultsKey] mutableCopy];
    if (!seeded) {
        seeded = [NSMutableArray array];
        if ([defaults boolForKey:kSeededDefaultsKey]) {
            [seeded addObjectsFromArray:@[@"https://example.com/", @"https://www.xbox.com/play", @"https://www.youtube.com/", @"https://www.google.com/"]];
        }
    }
    BOOL changed = NO;
    NSMutableSet *existingSites = [NSMutableSet set];
    for (id entry in stored) {
        if ([entry isKindOfClass:[NSArray class]] && [entry count] > 0 && [[entry firstObject] isKindOfClass:[NSString class]]) {
            NSString *site = [BrowserContentBlocker siteForHost:[NSURL URLWithString:[entry firstObject]].host];
            if (site) {
                [existingSites addObject:site];
            }
        }
    }
    for (NSUInteger index = 0; index < defaultsList.count; index++) {
        NSArray *entry = defaultsList[index];
        if ([seeded containsObject:entry[0]]) {
            continue;
        }
        [seeded addObject:entry[0]];
        changed = YES;
        NSString *site = [BrowserContentBlocker siteForHost:[NSURL URLWithString:entry[0]].host];
        if (site && ![existingSites containsObject:site]) {
            [stored insertObject:entry atIndex:MIN(index, stored.count)];
            [existingSites addObject:site];
        }
    }
    if (changed) {
        [defaults setObject:stored forKey:kFavoritesDefaultsKey];
        [defaults setObject:seeded forKey:kSeededURLsDefaultsKey];
        [defaults setBool:YES forKey:kSeededDefaultsKey];
    }

    NSMutableArray *bookmarks = [NSMutableArray array];
    for (id entry in stored) {
        if (![entry isKindOfClass:[NSArray class]] || [entry count] == 0 || ![[entry firstObject] isKindOfClass:[NSString class]]) {
            continue;
        }
        NSString *URLString = [entry firstObject];
        NSString *title = [entry count] > 1 && [entry[1] isKindOfClass:[NSString class]] ? entry[1] : @"";
        [bookmarks addObject:@[URLString, title]];
    }
    return bookmarks;
}

+ (void)addBookmarkWithTitle:(NSString *)title URLString:(NSString *)URLString {
    if (URLString.length == 0) {
        return;
    }
    NSMutableArray *stored = [[self bookmarks] mutableCopy];
    [stored addObject:@[URLString, title.length > 0 ? title : URLString]];
    [NSUserDefaults.standardUserDefaults setObject:stored forKey:kFavoritesDefaultsKey];
}

+ (void)removeBookmarkAtIndex:(NSUInteger)index {
    NSMutableArray *stored = [[self bookmarks] mutableCopy];
    if (index < stored.count) {
        [stored removeObjectAtIndex:index];
        [NSUserDefaults.standardUserDefaults setObject:stored forKey:kFavoritesDefaultsKey];
    }
}

#pragma mark - Page

+ (NSString *)escapeHTML:(NSString *)string {
    NSMutableString *escaped = [string ?: @"" mutableCopy];
    [escaped replaceOccurrencesOfString:@"&" withString:@"&amp;" options:0 range:NSMakeRange(0, escaped.length)];
    [escaped replaceOccurrencesOfString:@"<" withString:@"&lt;" options:0 range:NSMakeRange(0, escaped.length)];
    [escaped replaceOccurrencesOfString:@">" withString:@"&gt;" options:0 range:NSMakeRange(0, escaped.length)];
    [escaped replaceOccurrencesOfString:@"\"" withString:@"&quot;" options:0 range:NSMakeRange(0, escaped.length)];
    [escaped replaceOccurrencesOfString:@"'" withString:@"&#39;" options:0 range:NSMakeRange(0, escaped.length)];
    return escaped;
}

+ (NSString *)tileHTMLForBookmark:(NSArray<NSString *> *)bookmark index:(NSUInteger)index {
    NSURL *URL = [NSURL URLWithString:bookmark[0]];
    NSString *host = URL.host ?: bookmark[0];
    if ([host hasPrefix:@"www."]) {
        host = [host substringFromIndex:4];
    }
    NSString *title = bookmark[1].length > 0 ? bookmark[1] : host;
    NSString *initial = title.length > 0 ? [title substringToIndex:[title rangeOfComposedCharacterSequenceAtIndex:0].length].uppercaseString : @"?";
    NSArray *palettes = @[ @"#7c3aed,#2563eb", @"#16a34a,#0d9488", @"#dc2626,#ea580c", @"#2563eb,#06b6d4",
                           @"#db2777,#9333ea", @"#ca8a04,#ea580c", @"#0891b2,#4f46e5", @"#475569,#0f172a" ];
    NSString *palette = palettes[index % palettes.count];
    NSString *icon = [NSString stringWithFormat:@"https://www.google.com/s2/favicons?sz=128&domain=%@", [self escapeHTML:URL.host ?: @""]];
    return [NSString stringWithFormat:
        @"<a class=\"tile\" href=\"%@\">"
        "<div class=\"icon\" style=\"background:linear-gradient(135deg,%@)\"><span>%@</span>"
        "<img src=\"%@\" alt=\"\" onload=\"if(this.naturalWidth>16)this.parentNode.classList.add('has-img')\"></div>"
        "<div class=\"name\">%@</div><div class=\"host\">%@</div></a>",
        [self escapeHTML:bookmark[0]], palette, [self escapeHTML:initial], icon, [self escapeHTML:title], [self escapeHTML:host]];
}

+ (NSString *)pageHTML {
    NSMutableString *tiles = [NSMutableString string];
    [[self bookmarks] enumerateObjectsUsingBlock:^(NSArray<NSString *> *bookmark, NSUInteger index, __unused BOOL *stop) {
        [tiles appendString:[self tileHTMLForBookmark:bookmark index:index]];
    }];
    [tiles appendString:@"<a class=\"tile add\" href=\"browser://bookmarks\"><div class=\"icon\"><span>+</span></div>"
                        "<div class=\"name\">Edit Bookmarks</div><div class=\"host\">Add or remove</div></a>"];

    return [NSString stringWithFormat:@"<!DOCTYPE html><html><head><meta charset=\"utf-8\"><title>Home</title>"
        "<meta name=\"viewport\" content=\"width=1920\"><style>"
        "*{box-sizing:border-box;margin:0;padding:0}"
        "html,body{min-height:100%%;background:#05060a;color:#f5f7fb;font-family:-apple-system,'SF Pro Display',Helvetica,sans-serif;-webkit-font-smoothing:antialiased}"
        "body{background:radial-gradient(1200px 700px at 15%% -10%%,rgba(99,102,241,.35),transparent 60%%),"
        "radial-gradient(1000px 600px at 100%% 110%%,rgba(14,165,233,.25),transparent 60%%),#05060a;padding:120px 140px 80px}"
        "header{display:flex;align-items:flex-end;justify-content:space-between;margin-bottom:56px}"
        "#clock{font-size:120px;font-weight:200;letter-spacing:-3px;line-height:1}"
        "#greeting{font-size:34px;color:rgba(255,255,255,.65);margin-top:14px;font-weight:500}"
        ".shield{display:flex;align-items:center;gap:14px;padding:16px 26px;border-radius:999px;background:rgba(34,197,94,.12);"
        "border:1px solid rgba(34,197,94,.35);color:#86efac;font-size:26px;font-weight:600}"
        ".shield i{width:14px;height:14px;border-radius:50%%;background:#22c55e;box-shadow:0 0 16px #22c55e}"
        ".search{display:flex;align-items:center;gap:22px;height:96px;padding:0 40px;border-radius:48px;text-decoration:none;color:rgba(255,255,255,.7);"
        "background:rgba(255,255,255,.08);border:1px solid rgba(255,255,255,.14);font-size:36px;margin-bottom:64px;"
        "box-shadow:0 20px 60px rgba(0,0,0,.35);transition:transform .2s,background .2s}"
        ".search:hover{background:rgba(255,255,255,.14);transform:scale(1.01)}"
        "h2{font-size:30px;font-weight:600;color:rgba(255,255,255,.55);letter-spacing:2px;text-transform:uppercase;margin-bottom:28px}"
        ".grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(250px,1fr));gap:36px}"
        ".tile{display:flex;flex-direction:column;align-items:center;padding:36px 20px 30px;border-radius:32px;text-decoration:none;color:inherit;"
        "background:rgba(255,255,255,.06);border:1px solid rgba(255,255,255,.1);transition:transform .2s,background .2s,box-shadow .2s}"
        ".tile:hover{transform:scale(1.06);background:rgba(255,255,255,.13);box-shadow:0 24px 60px rgba(0,0,0,.5)}"
        ".icon{position:relative;width:120px;height:120px;border-radius:30px;display:flex;align-items:center;justify-content:center;"
        "font-size:58px;font-weight:700;color:#fff;overflow:hidden;box-shadow:0 12px 30px rgba(0,0,0,.4)}"
        ".icon img{position:absolute;inset:0;width:100%%;height:100%%;object-fit:contain;padding:20px;background:#fff;opacity:0}"
        ".icon.has-img img{opacity:1}"
        ".add .icon{background:rgba(255,255,255,.1);border:2px dashed rgba(255,255,255,.35);font-weight:300}"
        ".name{margin-top:24px;font-size:30px;font-weight:600;text-align:center;max-width:100%%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}"
        ".host{margin-top:6px;font-size:22px;color:rgba(255,255,255,.45);max-width:100%%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}"
        "footer{margin-top:64px;font-size:24px;color:rgba(255,255,255,.4)}"
        "</style></head><body>"
        "<header><div><div id=\"clock\"></div><div id=\"greeting\"></div></div>"
        "<div class=\"shield\"><i></i>Ad &amp; Pop-up Shield On · %lu networks blocked · Site lock active</div></header>"
        "<a class=\"search\" href=\"browser://search\"><svg width=\"40\" height=\"40\" viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2.4\">"
        "<circle cx=\"11\" cy=\"11\" r=\"7\"/><path d=\"M20 20l-4-4\"/></svg>Search Google or enter a website</a>"
        "<h2>Bookmarks</h2><div class=\"grid\">%@</div>"
        "<footer>Tip: single-tap Play/Pause for the Quick Menu. If a page sends you somewhere you didn't ask for, it's blocked automatically.</footer>"
        "<script>(function(){function t(){var d=new Date(),h=d.getHours();"
        "document.getElementById('clock').textContent=d.toLocaleTimeString([], {hour:'numeric',minute:'2-digit'});"
        "document.getElementById('greeting').textContent=(h<12?'Good morning':h<18?'Good afternoon':'Good evening')+' · '+"
        "d.toLocaleDateString([], {weekday:'long',day:'numeric',month:'long'});}t();setInterval(t,10000);})();</script>"
        "</body></html>", (unsigned long)BrowserContentBlocker.blockedDomainCount, tiles];
}

#pragma mark - WKURLSchemeHandler

- (void)webView:(id)webView startURLSchemeTask:(id)task {
    (void)webView;
    NSURLRequest *request = ((id (*)(id, SEL))objc_msgSend)(task, NSSelectorFromString(@"request"));
    NSData *data = [[BrowserHomePage pageHTML] dataUsingEncoding:NSUTF8StringEncoding];
    NSURLResponse *response = [[NSHTTPURLResponse alloc] initWithURL:request.URL ?: [NSURL URLWithString:BrowserHomePageURLString]
                                                          statusCode:200
                                                         HTTPVersion:@"HTTP/1.1"
                                                        headerFields:@{ @"Content-Type": @"text/html; charset=utf-8",
                                                                        @"Content-Length": @(data.length).stringValue }];
    ((void (*)(id, SEL, id))objc_msgSend)(task, NSSelectorFromString(@"didReceiveResponse:"), response);
    ((void (*)(id, SEL, id))objc_msgSend)(task, NSSelectorFromString(@"didReceiveData:"), data);
    ((void (*)(id, SEL))objc_msgSend)(task, NSSelectorFromString(@"didFinish"));
}

- (void)webView:(id)webView stopURLSchemeTask:(id)task {
    (void)webView;
    (void)task;
}

@end
