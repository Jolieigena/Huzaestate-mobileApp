#import <React/RCTBridgeModule.h>
#import <AuthenticationServices/AuthenticationServices.h>
#import <UIKit/UIKit.h>

// Opens a web page in Apple's secure sign-in sheet and returns the address it finished on. Used for Google sign-in, which Google
// refuses inside an app's own web view but allows here. The sheet closes by itself when the page goes to an address that starts with
// the given scheme (for HuzaEstate, huzaestate://signin), and only this app receives that address.
@interface HuzaWebAuth : NSObject <RCTBridgeModule, ASWebAuthenticationPresentationContextProviding>
@property (nonatomic, strong) ASWebAuthenticationSession *session;
@end

@implementation HuzaWebAuth

RCT_EXPORT_MODULE();

+ (BOOL)requiresMainQueueSetup
{
  return YES;
}

- (dispatch_queue_t)methodQueue
{
  return dispatch_get_main_queue();
}

RCT_EXPORT_METHOD(start:(NSString *)urlString
                  callbackScheme:(NSString *)callbackScheme
                  resolver:(RCTPromiseResolveBlock)resolve
                  rejecter:(RCTPromiseRejectBlock)reject)
{
  NSURL *url = [NSURL URLWithString:urlString];
  if (url == nil) {
    reject(@"web_auth_failed", @"Invalid sign-in address", nil);
    return;
  }
  if (self.session != nil) {
    [self.session cancel];
    self.session = nil;
  }
  __weak HuzaWebAuth *weakSelf = self;
  self.session = [[ASWebAuthenticationSession alloc] initWithURL:url
                                               callbackURLScheme:callbackScheme
                                               completionHandler:^(NSURL *callbackURL, NSError *error) {
    weakSelf.session = nil;
    if (callbackURL != nil) {
      resolve(callbackURL.absoluteString);
    } else if (error != nil && error.code == ASWebAuthenticationSessionErrorCodeCanceledLogin) {
      resolve([NSNull null]);
    } else {
      reject(@"web_auth_failed", error.localizedDescription ?: @"Sign-in failed", error);
    }
  }];
  self.session.presentationContextProvider = self;
  // Share Safari's sign-ins, so someone already signed in to Google there only has to pick an account.
  self.session.prefersEphemeralWebBrowserSession = NO;
  if (![self.session start]) {
    self.session = nil;
    reject(@"web_auth_failed", @"Could not open the sign-in sheet", nil);
  }
}

- (ASPresentationAnchor)presentationAnchorForWebAuthenticationSession:(ASWebAuthenticationSession *)session
{
  for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
    if (![scene isKindOfClass:UIWindowScene.class]) continue;
    for (UIWindow *window in ((UIWindowScene *)scene).windows) {
      if (window.isKeyWindow) return window;
    }
  }
  for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
    if ([scene isKindOfClass:UIWindowScene.class] && ((UIWindowScene *)scene).windows.count > 0) {
      return ((UIWindowScene *)scene).windows.firstObject;
    }
  }
  return [[UIWindow alloc] init];
}

@end
