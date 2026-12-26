const requiredKeys = ['VITE_SUPABASE_URL', 'VITE_SUPABASE_PUBLISHABLE_KEY'] as const

export function missingConfigKeys(env: ImportMetaEnv): string[] {
  return requiredKeys.filter((key) => !env[key])
}
