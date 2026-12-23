#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

extern NSString * const BrowserHomePageURLString;

// Serves browser://home and stores its bookmarks in the existing FAVORITES list.
@interface BrowserHomePage : NSObject

+ (instancetype)sharedHandler;
+ (BOOL)isBrowserURL:(nullable NSURL *)URL;
+ (BOOL)isHomePageURL:(nullable NSURL *)URL;
// Each bookmark is @[URLString, title].
+ (NSArray<NSArray<NSString *> *> *)bookmarks;
+ (void)addBookmarkWithTitle:(NSString *)title URLString:(NSString *)URLString;
+ (void)removeBookmarkAtIndex:(NSUInteger)index;

@end

NS_ASSUME_NONNULL_END
