// =====================================================================
// supabase.js — conexión con Supabase (el único sitio con la URL y la clave).
// Se carga justo después de supabase-js (CDN).
// =====================================================================

// ---------------------------------------------------------------------
// Conexión con Supabase
// La publishable key es pública: la seguridad la ponen las políticas RLS.
// ---------------------------------------------------------------------
const SUPABASE_URL = 'https://nncbopqhqbxvyicclxpn.supabase.co';
const SUPABASE_KEY = 'sb_publishable_b4qecmsxCXWYXQhqulTwxA_Cj9Qb1q4';
const cliente = window.supabase.createClient(SUPABASE_URL, SUPABASE_KEY);

