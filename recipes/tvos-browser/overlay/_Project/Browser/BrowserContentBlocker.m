#import "BrowserContentBlocker.h"

#import <objc/message.h>

@implementation BrowserContentBlocker

+ (NSArray<NSString *> *)adDomains {
    static NSArray<NSString *> *domains;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        domains = @[
        @"doubleclick.net", @"googlesyndication.com", @"googleadservices.com", @"googletagservices.com",
        @"2mdn.net", @"adnxs.com", @"adsrvr.org", @"criteo.com",
        @"criteo.net", @"rubiconproject.com", @"pubmatic.com", @"openx.net",
        @"casalemedia.com", @"indexww.com", @"contextweb.com", @"sharethrough.com",
        @"smartadserver.com", @"teads.tv", @"33across.com", @"bidswitch.net",
        @"adform.net", @"adroll.com", @"lijit.com", @"sovrn.com",
        @"gumgum.com", @"triplelift.com", @"3lift.com", @"spotxchange.com",
        @"spotx.tv", @"springserve.com", @"yieldmo.com", @"adtelligent.com",
        @"vidoomy.com", @"primis.tech", @"connatix.com", @"aniview.com",
        @"undertone.com", @"serving-sys.com", @"flashtalking.com", @"innovid.com",
        @"lkqd.net", @"adition.com", @"smaato.net", @"adzerk.net",
        @"zedo.com", @"advertising.com", @"adtechus.com", @"yieldlab.net",
        @"improvedigital.com", @"emxdgt.com", @"sonobi.com", @"rhythmone.com",
        @"amazon-adsystem.com", @"media.net", @"moatads.com", @"doubleverify.com",
        @"adsafeprotected.com", @"scorecardresearch.com", @"quantserve.com", @"ads-twitter.com",
        @"ads.yahoo.com", @"adfox.ru", @"taboola.com", @"outbrain.com",
        @"zemanta.com", @"revcontent.com", @"mgid.com", @"adskeeper.com",
        @"adskeeper.co.uk", @"zergnet.com", @"content.ad", @"popin.cc",
        @"dable.io", @"adblade.com", @"nativo.com", @"infolinks.com",
        @"bidvertiser.com", @"popads.net", @"popcash.net", @"propellerads.com",
        @"propellerclick.com", @"onclickads.net", @"onclkds.com", @"adsterra.com",
        @"exoclick.com", @"exosrv.com", @"magsrv.com", @"realsrv.com",
        @"juicyads.com", @"trafficjunky.net", @"trafficjunky.com", @"trafficstars.com",
        @"tsyndicate.com", @"hilltopads.net", @"hilltopads.com", @"clickadu.com",
        @"adcash.com", @"admaven.com", @"ad-maven.com", @"popmyads.com",
        @"a-ads.com", @"coinzilla.com", @"coinzilla.io", @"bitmedia.io",
        @"monetag.com", @"richads.com", @"pushground.com", @"galaksion.com",
        @"evadav.com", @"clickaine.com", @"adspyglass.com", @"ero-advertising.com", @"spendsdetachment.com", @"netriven.com", @"povsog.com",
        @"plugrush.com", @"adxpansion.com", @"trafficfactory.biz", @"highperformanceformat.com",
        @"profitablegatecpm.com",
        ];
    });
    return domains;
}

+ (NSUInteger)blockedDomainCount {
    return [self adDomains].count + 1; // adservice.google.* is matched separately.
}

+ (NSString *)adSelector {
    return [@[
        @"ins.adsbygoogle", @".adsbygoogle", @"iframe[id^='google_ads_iframe_']", @"div[id^='div-gpt-ad']",
        @"div[id^='google_ads_']", @"[data-google-query-id]", @"[data-ad-slot]", @"[data-ad-unit-path]",
        @"amp-ad", @"amp-embed[type='taboola']", @"amp-embed[type='outbrain']", @".GoogleActiveViewElement",
        @".trc_rbox_container", @".trc_related_container", @"div[id^='taboola-']", @".OUTBRAIN", @".ob-widget",
        @"div[id^='mgid_']", @".mgbox", @".ad-banner", @".ad-slot", @".ad-unit", @".adunit", @".ad-container",
        @".ad-wrapper", @".advertisement", @".banner-ad", @".sponsored-ad", @".ad-placeholder",
        @"[aria-label='Advertisement']", @"iframe[src*='doubleclick.net']", @"iframe[src*='googlesyndication.com']",
        @"iframe[src*='amazon-adsystem.com']", @"iframe[src*='adnxs.com']",
    ] componentsJoinedByString:@","];
}

+ (NSString *)rulesJSON {
    NSMutableArray *rules = [NSMutableArray array];
    // No load-type restriction: ad networks are blocked as subresources and as redirect or pop-under pages.
    NSMutableArray *filters = [NSMutableArray arrayWithObject:@"^https?://adservice\\.google\\.[a-z.]+(:[0-9]+)?/"];
    for (NSString *domain in [self adDomains]) {
        NSString *escaped = [domain stringByReplacingOccurrencesOfString:@"." withString:@"\\."];
        [filters addObject:[NSString stringWithFormat:@"^https?://([a-z0-9-]+\\.)*%@\\.?(:[0-9]+)?/", escaped]];
    }
    for (NSString *filter in filters) {
        [rules addObject:@{ @"trigger": @{ @"url-filter": filter }, @"action": @{ @"type": @"block" } }];
    }
    [rules addObject:@{
        @"trigger": @{ @"url-filter": @".*" },
        @"action": @{ @"type": @"css-display-none", @"selector": [self adSelector] },
    }];
    NSData *data = [NSJSONSerialization dataWithJSONObject:rules options:0 error:nil];
    return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
}

+ (NSString *)bundledScriptNamed:(NSString *)name {
    NSURL *URL = [NSBundle.mainBundle URLForResource:name withExtension:@"js"];
    NSString *script = URL != nil ? [NSString stringWithContentsOfURL:URL encoding:NSUTF8StringEncoding error:nil] : nil;
    if (script.length == 0) {
        NSLog(@"[BrowserContentBlocker] %@.js is missing from the app bundle.", name);
        return @"";
    }
    return script;
}

+ (NSString *)pageShieldScript {
    static NSString *script;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSData *domains = [NSJSONSerialization dataWithJSONObject:[self adDomains] options:0 error:nil];
        NSData *selector = [NSJSONSerialization dataWithJSONObject:@[ [self adSelector] ] options:0 error:nil];
        NSString *selectorArray = [[NSString alloc] initWithData:selector encoding:NSUTF8StringEncoding];
        NSString *selectorLiteral = [selectorArray substringWithRange:NSMakeRange(1, selectorArray.length - 2)];
        NSString *source = [self bundledScriptNamed:@"BrowserPageShield"];
        source = [source stringByReplacingOccurrencesOfString:@"__BROWSER_AD_DOMAINS__"
                                                   withString:[[NSString alloc] initWithData:domains encoding:NSUTF8StringEncoding]];
        script = [source stringByReplacingOccurrencesOfString:@"__BROWSER_AD_SELECTOR__" withString:selectorLiteral];
    });
    return script;
}

+ (NSString *)overlayRemovalScript {
    static NSString *script;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        script = [self bundledScriptNamed:@"BrowserOverlayRemoval"];
    });
    return script;
}

+ (void)installRulesInController:(id)controller completion:(void (^)(BOOL installed))completion {
    SEL addRules = NSSelectorFromString(@"addContentRuleList:");
    if (![controller respondsToSelector:addRules]) {
        NSLog(@"[BrowserContentBlocker] WebKit cannot install content rules.");
        completion(NO);
        return;
    }

    static dispatch_group_t preparation;
    static id compiledRules;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        preparation = dispatch_group_create();
        Class storeClass = NSClassFromString(@"WKContentRuleListStore");
        SEL defaultStore = NSSelectorFromString(@"defaultStore");
        SEL compileRules = NSSelectorFromString(@"compileContentRuleListForIdentifier:encodedContentRuleList:completionHandler:");
        id store = [storeClass respondsToSelector:defaultStore] ? ((id (*)(id, SEL))objc_msgSend)(storeClass, defaultStore) : nil;
        if (![store respondsToSelector:compileRules]) {
            NSLog(@"[BrowserContentBlocker] WebKit content rule compilation is unavailable.");
            return;
        }

        dispatch_group_enter(preparation);
        __block BOOL finished = NO;
        void (^finish)(id, NSError *) = ^(id ruleList, NSError *error) {
            if (finished) {
                return;
            }
            finished = YES;
            if (ruleList != nil && error == nil) {
                compiledRules = ruleList;
            } else {
                NSLog(@"[BrowserContentBlocker] Cannot prepare ad rules: %@.", error ?: @"no rule list returned");
            }
            dispatch_group_leave(preparation);
        };
        ((void (*)(id, SEL, id, id, id))objc_msgSend)(store, compileRules, @"BrowserAdRules", [self rulesJSON], ^(id ruleList, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                finish(ruleList, error);
            });
        });
        // A missing callback from the private tvOS runtime must not leave every tab waiting.
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            if (!finished) {
                NSLog(@"[BrowserContentBlocker] Timed out preparing ad rules.");
                finished = YES;
                dispatch_group_leave(preparation);
            }
        });
    });
    dispatch_group_notify(preparation, dispatch_get_main_queue(), ^{
        if (compiledRules != nil) {
            ((void (*)(id, SEL, id))objc_msgSend)(controller, addRules, compiledRules);
        }
        completion(compiledRules != nil);
    });
}

+ (NSString *)siteForHost:(NSString *)host {
    NSString *normalized = [host.lowercaseString stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"."]];
    NSArray<NSString *> *labels = [normalized componentsSeparatedByString:@"."];
    if (labels.count <= 2 ||
        [normalized rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"0123456789.:"].invertedSet].location == NSNotFound) {
        return normalized ?: @"";
    }
    static NSSet<NSString *> *secondLevelLabels;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        secondLevelLabels = [NSSet setWithArray:@[ @"ac", @"co", @"com", @"edu", @"go", @"gov", @"id", @"mil", @"ne", @"net", @"or", @"org" ]];
    });
    NSUInteger count = labels.count;
    BOOL countryCodeSuffix = labels[count - 1].length == 2 && [secondLevelLabels containsObject:labels[count - 2]];
    NSUInteger keep = countryCodeSuffix ? 3 : 2;
    return [[labels subarrayWithRange:NSMakeRange(count - keep, keep)] componentsJoinedByString:@"."];
}

+ (BOOL)isAdHost:(NSString *)host {
    NSString *normalized = [host.lowercaseString stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"."]];
    if (normalized.length == 0) {
        return NO;
    }
    if ([normalized hasPrefix:@"adservice.google."]) {
        return YES;
    }
    for (NSString *domain in [self adDomains]) {
        if ([normalized isEqualToString:domain] || [normalized hasSuffix:[@"." stringByAppendingString:domain]]) {
            return YES;
        }
    }
    return NO;
}

+ (BOOL)isHTTPURL:(NSURL *)URL {
    NSString *scheme = URL.scheme.lowercaseString;
    return URL.host.length > 0 && ([scheme isEqualToString:@"https"] || [scheme isEqualToString:@"http"]);
}

+ (BOOL)isSearchSite:(NSString *)site {
    return [site hasPrefix:@"google."] || [site hasPrefix:@"bing."] || [site isEqualToString:@"duckduckgo.com"] ||
        [site isEqualToString:@"startpage.com"] || [site isEqualToString:@"ecosia.org"];
}

+ (NSSet<NSString *> *)trustedSites {
    NSMutableSet<NSString *> *sites = [NSMutableSet setWithArray:@[
        // Sign-in and account providers that sites hand off to.
        @"live.com", @"microsoft.com", @"microsoftonline.com", @"xboxlive.com", @"xbox.com",
        @"google.com", @"apple.com", @"icloud.com",
    ]];
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    for (id entry in [defaults arrayForKey:@"FAVORITES"]) {
        NSString *URLString = [entry isKindOfClass:[NSArray class]] && [entry count] > 0 ? [entry firstObject] : nil;
        NSString *host = [URLString isKindOfClass:[NSString class]] ? [NSURL URLWithString:URLString].host : nil;
        if (host.length > 0) {
            [sites addObject:[self siteForHost:host]];
        }
    }
    [sites addObjectsFromArray:[defaults arrayForKey:@"BrowserAllowedSites"] ?: @[]];
    return sites;
}

+ (void)allowSiteForHost:(NSString *)host {
    NSString *site = [self siteForHost:host];
    if (site.length == 0 || [self isAdHost:host]) {
        return;
    }
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSMutableArray *sites = [[defaults arrayForKey:@"BrowserAllowedSites"] mutableCopy] ?: [NSMutableArray array];
    if (![sites containsObject:site]) {
        [sites addObject:site];
        [defaults setObject:sites forKey:@"BrowserAllowedSites"];
    }
}

+ (BOOL)shouldBlockNavigationToURL:(NSURL *)destinationURL
                           fromURL:(NSURL *)currentURL
                    navigationType:(NSInteger)navigationType
                        isRedirect:(BOOL)isRedirect
                     userRequested:(BOOL)userRequested
                followsRecentClick:(BOOL)followsRecentClick {
    if (userRequested || ![self isHTTPURL:destinationURL]) {
        return NO;
    }
    if ([self isAdHost:destinationURL.host]) {
        return YES;
    }
    // WKNavigationType: 1 form submitted, 2 back/forward, 3 reload, 4 form resubmitted.
    if (isRedirect || navigationType == 2 || navigationType == 3 || ![self isHTTPURL:currentURL]) {
        return NO;
    }
    NSString *destinationSite = [self siteForHost:destinationURL.host];
    NSString *sourceSite = [self siteForHost:currentURL.host];
    if ([destinationSite isEqualToString:sourceSite] || [self isSearchSite:sourceSite] ||
        [[self trustedSites] containsObject:destinationSite]) {
        return NO;
    }
    return !((navigationType == 1 || navigationType == 4) && followsRecentClick);
}

+ (BOOL)allowsNewWindowForAction:(id)action request:(NSURLRequest *)request navigationType:(NSInteger)navigationType {
    static const NSInteger linkActivated = 0; // WKNavigationTypeLinkActivated
    NSURL *URL = request.URL;
    NSString *scheme = URL.scheme.lowercaseString;
    if (navigationType != linkActivated || URL.host.length == 0 ||
        !([scheme isEqualToString:@"https"] || [scheme isEqualToString:@"http"])) {
        return NO;
    }

    // A scripted anchor click can also look like a link activation to WebKit.
    SEL isUserInitiated = NSSelectorFromString(@"_isUserInitiated");
    return [action respondsToSelector:isUserInitiated] && ((BOOL (*)(id, SEL))objc_msgSend)(action, isUserInitiated);
}

@end
