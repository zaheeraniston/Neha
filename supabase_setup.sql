-- Run this once in your Supabase Dashboard -> SQL Editor
-- Project: Neha & Neha Viewer (Neurox Technology)

CREATE TABLE IF NOT EXISTS public.neha_devices (
  device_id TEXT PRIMARY KEY,
  device_name TEXT NOT NULL DEFAULT 'Neha Device',
  pairing_code TEXT NOT NULL,
  code_expires_at TIMESTAMPTZ NOT NULL,
  paired_tokens JSONB NOT NULL DEFAULT '[]'::jsonb,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_neha_devices_code
  ON public.neha_devices (pairing_code);

CREATE TABLE IF NOT EXISTS public.neha_daily_reports (
  id BIGSERIAL PRIMARY KEY,
  device_id TEXT NOT NULL REFERENCES public.neha_devices(device_id) ON DELETE CASCADE,
  date_str TEXT NOT NULL,
  report_json JSONB NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (device_id, date_str)
);

CREATE INDEX IF NOT EXISTS idx_neha_reports_device_date
  ON public.neha_daily_reports (device_id, date_str);

ALTER TABLE public.neha_devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.neha_daily_reports ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow anon access to neha_devices" ON public.neha_devices;
CREATE POLICY "Allow anon access to neha_devices"
  ON public.neha_devices FOR ALL TO anon, authenticated
  USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow anon access to neha_daily_reports" ON public.neha_daily_reports;
CREATE POLICY "Allow anon access to neha_daily_reports"
  ON public.neha_daily_reports FOR ALL TO anon, authenticated
  USING (true) WITH CHECK (true);

CREATE OR REPLACE FUNCTION public.pair_neha_viewer(
  p_code TEXT,
  p_device_id TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_device public.neha_devices%ROWTYPE;
  v_token TEXT;
BEGIN
  SELECT * INTO v_device
  FROM public.neha_devices
  WHERE pairing_code = trim(p_code)
    AND (updated_at > now() - interval '5 minutes' OR code_expires_at > now())
    AND (p_device_id IS NULL OR device_id = p_device_id)
  ORDER BY updated_at DESC
  LIMIT 1;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'Invalid or expired 6-digit code');
  END IF;

  v_token := encode(gen_random_bytes(18), 'hex');

  UPDATE public.neha_devices
  SET paired_tokens = coalesce(paired_tokens, '[]'::jsonb) || to_jsonb(v_token),
      updated_at = now()
  WHERE device_id = v_device.device_id;

  RETURN jsonb_build_object(
    'ok', true,
    'device_id', v_device.device_id,
    'device_name', v_device.device_name,
    'token', v_token
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.disconnect_neha_viewer(
  p_device_id TEXT,
  p_token TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  UPDATE public.neha_devices
  SET paired_tokens = COALESCE(
    (
      SELECT jsonb_agg(elem)
      FROM jsonb_array_elements_text(paired_tokens) AS elem
      WHERE elem <> p_token
    ),
    '[]'::jsonb
  ),
  updated_at = now()
  WHERE device_id = p_device_id;

  RETURN jsonb_build_object('ok', true);
END;
$$;

INSERT INTO storage.buckets (id, name, public)
VALUES ('neha-media', 'neha-media', true)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Allow anon upload neha-media" ON storage.objects;
CREATE POLICY "Allow anon upload neha-media"
  ON storage.objects FOR INSERT TO anon, authenticated
  WITH CHECK (bucket_id = 'neha-media');

DROP POLICY IF EXISTS "Allow public read neha-media" ON storage.objects;
CREATE POLICY "Allow public read neha-media"
  ON storage.objects FOR SELECT TO anon, authenticated
  USING (bucket_id = 'neha-media');
