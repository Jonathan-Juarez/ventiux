import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const WEBHOOK_TOLERANCE_SECONDS = 300;

function timingSafeEqualHex(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

async function verifyStripeSignature(payload: string, header: string, secret: string): Promise<boolean> {
  const parts = header.split(",").map((p) => p.trim());
  const timestampStr = parts.find((p) => p.startsWith("t="))?.slice(2);
  const signatures = parts.filter((p) => p.startsWith("v1=")).map((p) => p.slice(3));
  if (!timestampStr || signatures.length === 0) return false;

  const timestamp = Number(timestampStr);
  if (!Number.isFinite(timestamp)) return false;
  const nowSec = Math.floor(Date.now() / 1000);
  if (Math.abs(nowSec - timestamp) > WEBHOOK_TOLERANCE_SECONDS) return false;

  const encoder = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    encoder.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const mac = await crypto.subtle.sign("HMAC", key, encoder.encode(`${timestampStr}.${payload}`));
  const expectedHex = Array.from(new Uint8Array(mac))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
  return signatures.some((sig) => timingSafeEqualHex(sig, expectedHex));
}

function mapStripeStatus(stripeStatus?: string): "trialing" | "active" | "past_due" | "canceled" {
  switch (stripeStatus) {
    case "trialing":
      return "trialing";
    case "active":
      return "active";
    case "past_due":
    case "unpaid":
    case "incomplete":
      return "past_due";
    default:
      return "canceled";
  }
}

async function fetchSubscriptionPeriodEnd(subId: string, stripeSecret?: string): Promise<string | null> {
  if (!stripeSecret || !subId) return null;
  try {
    const res = await fetch(`https://api.stripe.com/v1/subscriptions/${encodeURIComponent(subId)}`, {
      headers: { Authorization: `Bearer ${stripeSecret}` },
    });
    if (!res.ok) return null;
    const data = await res.json();
    const epoch = data?.current_period_end ?? data?.items?.data?.[0]?.current_period_end;
    return typeof epoch === "number" ? new Date(epoch * 1000).toISOString() : null;
  } catch {
    return null;
  }
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return new Response("Method not allowed", { status: 405 });
  }

  const webhookSecret = Deno.env.get("STRIPE_WEBHOOK_SECRET");
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const stripeSecret = Deno.env.get("STRIPE_SECRET_KEY");
  if (!webhookSecret || !supabaseUrl || !serviceRoleKey) {
    return new Response("Missing server configuration", { status: 500 });
  }

  const sigHeader = req.headers.get("stripe-signature");
  if (!sigHeader) {
    return new Response("Missing signature", { status: 400 });
  }

  const rawBody = await req.text();
  const valid = await verifyStripeSignature(rawBody, sigHeader, webhookSecret);
  if (!valid) {
    return new Response("Invalid signature", { status: 400 });
  }

  let event: { type?: string; data?: { object?: Record<string, unknown> } };
  try {
    event = JSON.parse(rawBody);
  } catch {
    return new Response("Invalid JSON", { status: 400 });
  }

  const obj = event.data?.object ?? {};
  const supabase = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const nowIso = new Date().toISOString();

  try {
    switch (event.type) {
      case "checkout.session.completed": {
        const userId = typeof obj.client_reference_id === "string" ? obj.client_reference_id : "";
        if (!UUID_RE.test(userId)) break;
        const customerId = typeof obj.customer === "string" ? obj.customer : null;
        const subscriptionId = typeof obj.subscription === "string" ? obj.subscription : null;
        const fetchedEnd = subscriptionId ? await fetchSubscriptionPeriodEnd(subscriptionId, stripeSecret) : null;
        const fallbackEnd = new Date(Date.now() + 31 * 24 * 60 * 60 * 1000).toISOString();
        const { error } = await supabase
          .from("user_subscriptions")
          .upsert({
            user_id: userId,
            status: "active",
            stripe_customer_id: customerId,
            stripe_subscription_id: subscriptionId,
            current_period_end: fetchedEnd ?? fallbackEnd,
            updated_at: nowIso,
          }, { onConflict: "user_id" });
        if (error) throw error;
        break;
      }

      case "invoice.paid": {
        const subscriptionId = typeof obj.subscription === "string" ? obj.subscription : null;
        const customerId = typeof obj.customer === "string" ? obj.customer : null;
        const lines = obj.lines as { data?: Array<{ period?: { end?: number } }> } | undefined;
        const lineEnd = lines?.data?.[0]?.period?.end;
        const periodEnd = typeof lineEnd === "number"
          ? new Date(lineEnd * 1000).toISOString()
          : (subscriptionId ? await fetchSubscriptionPeriodEnd(subscriptionId, stripeSecret) : null);
        const query = supabase.from("user_subscriptions").update({
          status: "active",
          ...(periodEnd ? { current_period_end: periodEnd } : {}),
          updated_at: nowIso,
        });
        const { error } = subscriptionId
          ? await query.eq("stripe_subscription_id", subscriptionId)
          : (customerId ? await query.eq("stripe_customer_id", customerId) : { error: null });
        if (error) throw error;
        break;
      }

      case "invoice.payment_failed": {
        const subscriptionId = typeof obj.subscription === "string" ? obj.subscription : null;
        const customerId = typeof obj.customer === "string" ? obj.customer : null;
        const query = supabase.from("user_subscriptions").update({ status: "past_due", updated_at: nowIso });
        const { error } = subscriptionId
          ? await query.eq("stripe_subscription_id", subscriptionId)
          : (customerId ? await query.eq("stripe_customer_id", customerId) : { error: null });
        if (error) throw error;
        break;
      }

      case "customer.subscription.updated": {
        const subscriptionId = typeof obj.id === "string" ? obj.id : null;
        if (!subscriptionId) break;
        const epoch = typeof obj.current_period_end === "number" ? obj.current_period_end : null;
        const { error } = await supabase
          .from("user_subscriptions")
          .update({
            status: mapStripeStatus(typeof obj.status === "string" ? obj.status : undefined),
            ...(epoch ? { current_period_end: new Date(epoch * 1000).toISOString() } : {}),
            updated_at: nowIso,
          })
          .eq("stripe_subscription_id", subscriptionId);
        if (error) throw error;
        break;
      }

      case "customer.subscription.deleted": {
        const subscriptionId = typeof obj.id === "string" ? obj.id : null;
        const customerId = typeof obj.customer === "string" ? obj.customer : null;
        const query = supabase.from("user_subscriptions").update({ status: "canceled", updated_at: nowIso });
        const { error } = subscriptionId
          ? await query.eq("stripe_subscription_id", subscriptionId)
          : (customerId ? await query.eq("stripe_customer_id", customerId) : { error: null });
        if (error) throw error;
        break;
      }

      default:
        break;
    }
  } catch {
    return new Response("Database update failed", { status: 500 });
  }

  return new Response(JSON.stringify({ received: true }), {
    status: 200,
    headers: { "Content-Type": "application/json" },
  });
});
