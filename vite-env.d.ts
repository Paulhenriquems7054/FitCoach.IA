/// <reference types="vite/client" />

interface ImportMetaEnv {
  /** @deprecated Fase 047.1 — BYOK; não usar para segredos */
  readonly VITE_GEMINI_API_KEY?: string;
  readonly VITE_SUPABASE_URL: string;
  readonly VITE_SUPABASE_ANON_KEY: string;
  readonly VITE_AI_BACKEND_URL: string;
  readonly MODE: string;
  readonly DEV: boolean;
  readonly PROD: boolean;
  readonly SSR: boolean;
}

interface ImportMeta {
  readonly env: ImportMetaEnv;
}

