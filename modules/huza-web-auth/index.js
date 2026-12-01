import { NativeModules, Platform } from 'react-native';

/** Opens `url` in Apple's secure sign-in sheet and resolves with the address it finished on (an address that starts with
 *  `callbackScheme`), or null if the person closed the sheet. iOS only: resolves null elsewhere or when the module is missing. */
export function startWebAuth(url, callbackScheme) {
  const native = NativeModules.HuzaWebAuth;
  if (Platform.OS !== 'ios' || !native) return Promise.resolve(null);
  return native.start(url, callbackScheme);
}

/** Sign in with Apple (Apple's own sheet). Resolves with { identityToken, email?, fullName? }, or null if the person cancelled.
 *  iOS only: resolves null elsewhere or when the module is missing. */
export function signInWithApple() {
  const native = NativeModules.HuzaWebAuth;
  if (Platform.OS !== 'ios' || !native || !native.signInWithApple) return Promise.resolve(null);
  return native.signInWithApple();
}
