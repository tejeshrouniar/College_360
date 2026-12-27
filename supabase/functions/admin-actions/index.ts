// College 360 — Supabase Edge Function: admin-actions
// Runs privileged operations using SUPABASE_SERVICE_ROLE_KEY stored ONLY in
// Supabase Edge Function secrets (never in Flutter client code).
//
// Deploy: supabase functions deploy admin-actions

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
    const authHeader = req.headers.get('Authorization') ?? '';

    const adminClient = createClient(supabaseUrl, serviceRoleKey, {
      global: { headers: { Authorization: authHeader } },
    });

    // Verify caller identity & admin role
    const { data: userData, error: userError } = await adminClient.auth.getUser();
    if (userError || !userData.user) {
      return json({ error: 'Unauthorized' }, 401);
    }

    const { data: isAdmin } = await adminClient
      .from('user_roles')
      .select('role_key')
      .eq('user_id', userData.user.id)
      .eq('role_key', 'admin')
      .maybeSingle();

    if (!isAdmin) {
      return json({ error: 'Forbidden: admin role required' }, 403);
    }

    const body = await req.json();
    const action = body?.action;

    if (action === 'assign_role') {
      const { target_user_id, role_key } = body;
      const { error } = await adminClient
        .from('user_roles')
        .upsert({ user_id: target_user_id, role_key, assigned_by: userData.user.id });
      if (error) return json({ error: error.message }, 400);

      await adminClient.from('audit_logs').insert({
        actor_id: userData.user.id,
        action: 'role.assigned',
        entity_type: 'user_roles',
        entity_id: target_user_id,
        metadata: { role_key },
      });

      return json({ ok: true });
    }

    if (action === 'broadcast_notice') {
      const { title, notice_body, category = 'general', target_roles = ['student', 'faculty'] } = body;
      const { data, error } = await adminClient
        .from('notices')
        .insert({
          title,
          body: notice_body,
          category,
          target_roles,
          published_by: userData.user.id,
        })
        .select()
        .single();
      if (error) return json({ error: error.message }, 400);
      return json({ ok: true, notice: data });
    }

    return json({ error: `Unknown action: ${String(action)}` }, 400);
  } catch (err) {
    return json({ error: err instanceof Error ? err.message : 'Server error' }, 500);
  }
});

function json(payload: unknown, status = 200) {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}
