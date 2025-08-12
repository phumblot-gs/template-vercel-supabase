import { createBrowserClient } from "@supabase/ssr";
import { getSupabasePublicEnv } from "./env";

export function createClient() {
  const { url, anonOrPublishableKey } = getSupabasePublicEnv();
  return createBrowserClient(url, anonOrPublishableKey);
}
