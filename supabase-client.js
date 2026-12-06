import { createClient } from "https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm";

const url = (window.SUPABASE_URL || "").trim();
const anonKey = (window.SUPABASE_ANON_KEY || "").trim();

if (!url || !anonKey || anonKey.includes("NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=sb_publishable_KiEbEHe0bfExhl3Be9AVCw_bDuvChIK")) {
  console.error("Supabase configuration is missing or incomplete in config.js");
  window.sb = null;
} else {
  window.sb = createClient(url, anonKey, {
    auth: {
      persistSession: true,
      autoRefreshToken: true,
      detectSessionInUrl: true
    }
  });
}

export const sb = window.sb;
