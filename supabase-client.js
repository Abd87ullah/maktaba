import { createClient } from "https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm";
const url=window.SUPABASE_URL, key=window.SUPABASE_ANON_KEY;
if(url && key && !url.includes("YOUR-PROJECT") && !key.includes("YOUR_SUPABASE")){ window.sb=createClient(url,key); }
else { window.sb=null; }
