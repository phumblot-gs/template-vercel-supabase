type SupabasePublicEnv = {
  url: string;
  anonOrPublishableKey: string;
};

/**
 * Resolve Supabase public environment variables for the current Vercel env.
 * In preview/development builds, prefer TEST_* variables when provided.
 * In production, use the standard variables.
 */
export function getSupabasePublicEnv(): SupabasePublicEnv {
  const vercelEnv = process.env.VERCEL_ENV;
  const isPreviewOrDev = vercelEnv !== "production";

  const testUrl = process.env.TEST_NEXT_PUBLIC_SUPABASE_URL;
  const testAnon =
    process.env.TEST_NEXT_PUBLIC_SUPABASE_PUBLISHABLE_OR_ANON_KEY ??
    process.env.TEST_NEXT_PUBLIC_SUPABASE_ANON_KEY;

  const prodUrl = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const prodAnon =
    process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_OR_ANON_KEY ??
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;

  const url = isPreviewOrDev && testUrl ? testUrl : (prodUrl as string);
  const anonOrPublishableKey =
    isPreviewOrDev && testAnon ? (testAnon as string) : (prodAnon as string);

  return { url, anonOrPublishableKey };
}


