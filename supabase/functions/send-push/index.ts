// Supabase Edge Function: send-push
// Looks up the recipient's FCM token and sends a push via the FCM HTTP v1 API.
// Called by the sender's app after transmitting a message.
//
// Required secret (set via `supabase secrets set`):
//   FCM_SERVICE_ACCOUNT_JSON  – full service account JSON from Firebase Console
//                               (Project Settings → Service Accounts → Generate new private key)

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

// ─── JWT helpers (RS256, Web Crypto) ──────────────────────────────────────────

function b64url(bytes: Uint8Array): string {
  return btoa(String.fromCharCode(...bytes))
    .replace(/=/g, '').replace(/\+/g, '-').replace(/\//g, '_');
}

function b64urlStr(str: string): string {
  return b64url(new TextEncoder().encode(str));
}

async function buildServiceAccountJwt(sa: {
  client_email: string;
  private_key: string;
}): Promise<string> {
  const now = Math.floor(Date.now() / 1000);

  // Strip PEM armour and decode the PKCS#8 DER
  const pemBody = sa.private_key
    .replace(/-----BEGIN PRIVATE KEY-----/, '')
    .replace(/-----END PRIVATE KEY-----/, '')
    .replace(/\n/g, '');
  const der = Uint8Array.from(atob(pemBody), (c) => c.charCodeAt(0));

  const key = await crypto.subtle.importKey(
    'pkcs8',
    der,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );

  const header  = b64urlStr(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const payload = b64urlStr(JSON.stringify({
    iss: sa.client_email,
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
    aud: 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600,
  }));

  const sigInput  = `${header}.${payload}`;
  const sigBytes  = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    key,
    new TextEncoder().encode(sigInput),
  );
  const sig = b64url(new Uint8Array(sigBytes));

  return `${sigInput}.${sig}`;
}

async function getAccessToken(sa: { client_email: string; private_key: string }): Promise<string> {
  const jwt = await buildServiceAccountJwt(sa);

  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: `grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer&assertion=${jwt}`,
  });

  if (!res.ok) {
    const err = await res.text();
    throw new Error(`Google token exchange failed: ${err}`);
  }
  const json = await res.json();
  return json.access_token as string;
}

// ─── Main handler ─────────────────────────────────────────────────────────────

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const { to_user_id, title, body, friend_id } = await req.json() as {
      to_user_id: string;
      title: string;
      body: string;
      friend_id?: string;
    };

    if (!to_user_id || !title || !body) {
      return new Response(
        JSON.stringify({ error: 'to_user_id, title, body are required' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL');
    const supabaseServiceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!supabaseUrl || !supabaseServiceRoleKey) {
      throw new Error('Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY');
    }

    // Look up the recipient's FCM token using the service role key (bypasses RLS)
    const supabase = createClient(supabaseUrl, supabaseServiceRoleKey);

    const { data: row, error } = await supabase
      .from('fcm_tokens')
      .select('token')
      .eq('user_id', to_user_id)
      .maybeSingle();

    if (error) throw new Error(`Token lookup failed: ${error.message}`);
    if (!row) {
      // Recipient has no FCM token registered — not an error
      return new Response(
        JSON.stringify({ skipped: true, reason: 'no_token' }),
        { headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const saJson = Deno.env.get('FCM_SERVICE_ACCOUNT_JSON');
    if (!saJson) throw new Error('FCM_SERVICE_ACCOUNT_JSON secret not set');

    const sa = JSON.parse(saJson) as { client_email: string; private_key: string; project_id: string };
    const accessToken = await getAccessToken(sa);

    const fcmUrl = `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`;
    const fcmRes = await fetch(fcmUrl, {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        message: {
          token: row.token,
          notification: { title, body },
          data: friend_id ? { friend_id } : undefined,
          android: {
            priority: 'HIGH',
            notification: {
              channel_id: 'veil_main_channel',
              default_vibrate_timings: true,
            },
          },
        },
      }),
    });

    const result = await fcmRes.json();
    if (!fcmRes.ok) throw new Error(`FCM error: ${JSON.stringify(result)}`);

    return new Response(
      JSON.stringify({ ok: true, name: result.name }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );
  } catch (err) {
    console.error('send-push error:', err);
    return new Response(
      JSON.stringify({ error: (err as Error).message }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );
  }
});
