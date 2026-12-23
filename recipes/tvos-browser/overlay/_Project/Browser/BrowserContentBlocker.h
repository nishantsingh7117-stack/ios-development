#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface BrowserContentBlocker : NSObject

@property (class, nonatomic, readonly) NSUInteger blockedDomainCount;

+ (void)installRulesInController:(nullable id)controller completion:(void (^)(BOOL installed))completion;
// Runs in every frame from document start, so ads are cleaned up even when WebKit rejects the compiled rules.
+ (NSString *)pageShieldScript;
// Removes any fixed overlay, dialog, or scroll lock the user wants gone, even when its close button fails.
+ (NSString *)overlayRemovalScript;
+ (NSString *)siteForHost:(nullable NSString *)host;
+ (BOOL)isAdHost:(nullable NSString *)host;
// Site lock: a page may only send the tab (or a new tab) to its own site. Navigations the user started
// from the browser, search results, bookmarked or allowed sites, and sign-in providers stay allowed.
+ (BOOL)shouldBlockNavigationToURL:(nullable NSURL *)destinationURL
                           fromURL:(nullable NSURL *)currentURL
                    navigationType:(NSInteger)navigationType
                        isRedirect:(BOOL)isRedirect
                     userRequested:(BOOL)userRequested
                followsRecentClick:(BOOL)followsRecentClick;
+ (void)allowSiteForHost:(nullable NSString *)host;
+ (BOOL)allowsNewWindowForAction:(id)action
                        request:(nullable NSURLRequest *)request
                 navigationType:(NSInteger)navigationType;

@end

NS_ASSUME_NONNULL_END
