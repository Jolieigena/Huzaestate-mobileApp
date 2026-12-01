import { NativeModules, Platform } from 'react-native';

/** Opens `url` in Apple's secure sign-in sheet and resolves with the address it finished on (an address that starts with
 *  `callbackScheme`), or null if the person closed the sheet. iOS only: resolves null elsewhere or when the module is missing. */
export function startWebAuth(url, callbackScheme) {
  const native = NativeModules.HuzaWebAuth;
  if (Platform.OS !== 'ios' || !native) return Promise.resolve(null);
  return native.start(url, callbackScheme);
}
