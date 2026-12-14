// 🌐 Supabase Edge Function: easyorders-webhook (نسخة 4 — أكتر من أكونت + تحديث الحالة)
// كل أكونت ليه رابط بـ ?src= في الآخر، مثلاً:
//   .../functions/v1/easyorders-webhook?src=care
//   .../functions/v1/easyorders-webhook?src=kidzzly
// الرابط من غير ?src (القديم بتاع Dream) بيتسجل dream
// ⚠️ لازم "Verify JWT" يفضل مقفول
// 🆕 نسخة 4: تغيير الحالة (تأكيد/إلغا من الواتساب) بيتحفظ — وتاريخ كل تغيير في payload.__status_log
import { createClient } from "npm:@supabase/supabase-js@2";

const json = (b: unknown, status = 200) =>
  new Response(JSON.stringify(b), { status, headers: { "Content-Type": "application/json" } });

function findOrder(x: any, depth = 0): any {
  if (!x || typeof x !== "object" || depth > 4) return null;
  if (x.full_name || x.phone || x.cart_items || x.total_cost) return x;
  for (const k of ["data", "order", "payload", "body", "record"]) {
    const r = findOrder(x[k], depth + 1);
    if (r) return r;
  }
  for (const v of Object.values(x)) {
    const r = findOrder(v, depth + 1);
    if (r) return r;
  }
  return null;
}

// 🔎 يلاقي الأوردر عندنا: بالـ id، ولو مالقاش بالـ id أو الـ short_id اللي جوه الـ payload
async function findRow(sb: any, oid: string) {
  for (const q of [
    () => sb.from("easy_orders").select("id, status, payload").eq("id", oid).limit(1),
    () => sb.from("easy_orders").select("id, status, payload").eq("payload->>id", oid).limit(1),
    () => sb.from("easy_orders").select("id, status, payload").eq("payload->>short_id", oid).limit(1),
  ]) {
    const { data } = await q();
    if (data && data.length) return data[0];
  }
  return null;
}

// ✏️ يحدّث الحالة ويسجل التغيير (من إيه لإيه وإمتى) — مايلمسش الأوردر اللي إحنا لاغينه بإيدنا
async function setStatus(sb: any, row: any, newStatus: string, oldStatus: string | null, via: string) {
  const p = row.payload || {};
  if (p.__cancel && row.status === "cancelled") return "ours-cancelled";
  if (String(row.status || "") === String(newStatus)) return "same";
  const log = Array.isArray(p.__status_log) ? p.__status_log : [];
  log.push({ from: oldStatus ?? row.status ?? null, to: newStatus, at: new Date().toISOString(), via });
  const { error } = await sb.from("easy_orders")
    .update({ status: newStatus, payload: { ...p, __status_log: log.slice(-20) }, updated_at: new Date().toISOString() })
    .eq("id", row.id);
  if (error) { console.log("⛔ status update error:", error.message); return "error"; }
  return "updated";
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response("ok", { status: 200 });

  const src = (new URL(req.url).searchParams.get("src") || "dream").trim().toLowerCase();
  const raw = await req.text();
  console.log(`📥 [${src}] webhook received:`, raw.slice(0, 3000));

  // سر اختياري لكل مصدر: EASY_SECRET_<SRC> (مثلاً EASY_SECRET_CARE) أو EASY_SECRET للكل
  const secret = Deno.env.get("EASY_SECRET_" + src.toUpperCase().replace(/[^A-Z0-9]/g, "_")) || Deno.env.get("EASY_SECRET");
  if (secret && (req.headers.get("secret") || "").trim() !== secret.trim()) {
    console.log("⛔ bad secret");
    return json({ error: "bad secret" }, 401);
  }

  let body: any;
  try { body = JSON.parse(raw); } catch { return json({ error: "bad json" }, 400); }

  const sb = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

  // 1️⃣ رسالة تغيير حالة صريحة من EasyOrders
  const ev = String(body?.event_type || body?.event || body?.type || "");
  if (/status/i.test(ev) && (body.order_id || body.id)) {
    const oid = String(body.order_id ?? body.id);
    const ns = String(body.new_status ?? body.status ?? "");
    const row = await findRow(sb, oid);
    if (!row) { console.log(`⚠️ [${src}] status update for unknown order`, oid, ns); return json({ ok: true, status_update: true, found: false }); }
    const r = await setStatus(sb, row, ns, body.old_status ?? null, "status-event");
    console.log(`🔁 [${src}] status ${oid}: ${body.old_status} → ${ns} (${r})`);
    return json({ ok: true, status_update: true, result: r });
  }

  // 2️⃣ أوردر (جديد أو متبعت تاني)
  const o = findOrder(body) ?? body;
  const id = String(o?.id ?? o?.order_id ?? o?.short_id ?? crypto.randomUUID());

  const old = await findRow(sb, id);
  if (old) {
    // الأوردر موجود عندنا — لو حالته اتغيرت (اتأكد/اتلغى) نحدّثها بس
    const ns = o?.status != null ? String(o.status) : "";
    const r = ns ? await setStatus(sb, old, ns, null, "order-resend") : "no-status";
    console.log(`🔁 [${src}] order resent ${id}: status=${ns} (${r})`);
    return json({ ok: true, id, existed: true, result: r });
  }

  const { error } = await sb.from("easy_orders").upsert(
    { id, source: src, status: o?.status ?? null, payload: o, updated_at: new Date().toISOString() },
    { onConflict: "id", ignoreDuplicates: true },
  );
  if (error) { console.log("⛔ db error:", error.message); return json({ error: error.message }, 500); }
  console.log(`✅ [${src}] saved order`, id);
  return json({ ok: true, id, source: src });
});
