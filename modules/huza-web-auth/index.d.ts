/** Opens `url` in Apple's secure sign-in sheet and resolves with the address it finished on, or null if it was closed. iOS only. */
export function startWebAuth(url: string, callbackScheme: string): Promise<string | null>;

export interface AppleSignInResult {
  identityToken: string;
  email?: string;
  fullName?: string;
}

/** Sign in with Apple. Resolves with Apple's identity token (and the email and name the first time), or null if cancelled. iOS only. */
export function signInWithApple(): Promise<AppleSignInResult | null>;
