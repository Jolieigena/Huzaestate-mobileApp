import { startWebAuth } from 'huza-web-auth';
import { SITE_URL } from './config';

/** Where the website's sign-in page (/app-signin) hands the session back; the sign-in sheet closes when it goes there. */
const CALLBACK_SCHEME = 'huzaestate';

export type WebSignInResult = { ok: true; sessionToken: string } | { ok: false; cancelled: true } | { ok: false; cancelled?: false; message: string };

/** iOS: Google sign-in through the website, in Apple's secure sign-in sheet (Google refuses sign-in inside the app's own web view).
 *  The person signs in on huzaestate.com/app-signin exactly as on the website; the page hands the new session back here. */
export async function signInThroughWebsite(mode: 'signin' | 'signup'): Promise<WebSignInResult> {
  try {
    const finishedAt = await startWebAuth(`${SITE_URL}/app-signin?mode=${mode}`, CALLBACK_SCHEME);
    if (!finishedAt) return { ok: false, cancelled: true };
    const query = finishedAt.split('?')[1] ?? '';
    const params = new Map(
      query.split('&').filter(Boolean).map((pair) => {
        const [key, value = ''] = pair.split('=');
        return [decodeURIComponent(key), decodeURIComponent(value)] as [string, string];
      }),
    );
    const sessionToken = params.get('token');
    if (sessionToken) return { ok: true, sessionToken };
    return { ok: false, cancelled: true };
  } catch (error) {
    const message = error instanceof Error ? error.message : '';
    return { ok: false, message: message || 'Could not sign in with Google. Please try again.' };
  }
}
