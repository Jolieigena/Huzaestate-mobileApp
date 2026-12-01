/** Opens `url` in Apple's secure sign-in sheet and resolves with the address it finished on, or null if it was closed. iOS only. */
export function startWebAuth(url: string, callbackScheme: string): Promise<string | null>;
