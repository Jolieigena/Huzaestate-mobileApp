#import <React/RCTBridgeModule.h>
#import <AuthenticationServices/AuthenticationServices.h>
#import <UIKit/UIKit.h>

// Opens a web page in Apple's secure sign-in sheet and returns the address it finished on. Used for Google sign-in, which Google
// refuses inside an app's own web view but allows here. The sheet closes by itself when the page goes to an address that starts with
// the given scheme (for HuzaEstate, huzaestate://signin), and only this app receives that address.
@interface HuzaWebAuth : NSObject <RCTBridgeModule, ASWebAuthenticationPresentationContextProviding, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding>
@property (nonatomic, strong) ASWebAuthenticationSession *session;
@property (nonatomic, strong) ASAuthorizationController *appleController;
@property (nonatomic, copy) RCTPromiseResolveBlock appleResolve;
@property (nonatomic, copy) RCTPromiseRejectBlock appleReject;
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

// Sign in with Apple (Apple's own sheet). Resolves with { identityToken, email, fullName } or null if the person cancelled. Apple
// gives the email and the name only the first time someone signs in to this app.
RCT_EXPORT_METHOD(signInWithApple:(RCTPromiseResolveBlock)resolve
                  rejecter:(RCTPromiseRejectBlock)reject)
{
  if (self.appleReject != nil) {
    self.appleReject(@"apple_cancelled", @"Replaced by a new sign-in", nil);
  }
  ASAuthorizationAppleIDProvider *provider = [[ASAuthorizationAppleIDProvider alloc] init];
  ASAuthorizationAppleIDRequest *request = [provider createRequest];
  request.requestedScopes = @[ASAuthorizationScopeFullName, ASAuthorizationScopeEmail];
  self.appleResolve = resolve;
  self.appleReject = reject;
  self.appleController = [[ASAuthorizationController alloc] initWithAuthorizationRequests:@[request]];
  self.appleController.delegate = self;
  self.appleController.presentationContextProvider = self;
  [self.appleController performRequests];
}

- (void)authorizationController:(ASAuthorizationController *)controller didCompleteWithAuthorization:(ASAuthorization *)authorization
{
  RCTPromiseResolveBlock resolve = self.appleResolve;
  RCTPromiseRejectBlock reject = self.appleReject;
  self.appleResolve = nil;
  self.appleReject = nil;
  self.appleController = nil;
  if (![authorization.credential isKindOfClass:ASAuthorizationAppleIDCredential.class]) {
    if (reject) reject(@"apple_failed", @"Unexpected sign-in result", nil);
    return;
  }
  ASAuthorizationAppleIDCredential *credential = (ASAuthorizationAppleIDCredential *)authorization.credential;
  NSString *identityToken = credential.identityToken ? [[NSString alloc] initWithData:credential.identityToken encoding:NSUTF8StringEncoding] : nil;
  if (identityToken == nil) {
    if (reject) reject(@"apple_failed", @"Apple did not return a sign-in token", nil);
    return;
  }
  NSMutableDictionary *result = [NSMutableDictionary dictionaryWithObject:identityToken forKey:@"identityToken"];
  if (credential.email.length > 0) result[@"email"] = credential.email;
  NSPersonNameComponents *name = credential.fullName;
  if (name != nil) {
    NSString *fullName = [NSPersonNameComponentsFormatter localizedStringFromPersonNameComponents:name style:NSPersonNameComponentsFormatterStyleDefault options:0];
    if (fullName.length > 0) result[@"fullName"] = fullName;
  }
  if (resolve) resolve(result);
}

- (void)authorizationController:(ASAuthorizationController *)controller didCompleteWithError:(NSError *)error
{
  RCTPromiseResolveBlock resolve = self.appleResolve;
  RCTPromiseRejectBlock reject = self.appleReject;
  self.appleResolve = nil;
  self.appleReject = nil;
  self.appleController = nil;
  if (error.code == ASAuthorizationErrorCanceled) {
    if (resolve) resolve([NSNull null]);
  } else if (reject) {
    reject(@"apple_failed", error.localizedDescription ?: @"Sign in with Apple failed", error);
  }
}

- (ASPresentationAnchor)presentationAnchorForAuthorizationController:(ASAuthorizationController *)controller
{
  return [self keyWindow];
}

- (UIWindow *)keyWindow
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

- (ASPresentationAnchor)presentationAnchorForWebAuthenticationSession:(ASWebAuthenticationSession *)session
{
  return [self keyWindow];
}

@end
