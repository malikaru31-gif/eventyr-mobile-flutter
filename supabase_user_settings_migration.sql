-- Migration: Create user_settings table for app preferences
-- Run this in your Supabase SQL editor

-- Create user_settings table
CREATE TABLE IF NOT EXISTS public.user_settings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  settings jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(user_id)
);

-- Create index for faster lookups
CREATE INDEX IF NOT EXISTS user_settings_user_id_idx ON public.user_settings(user_id);

-- Auto-update updated_at timestamp
CREATE OR REPLACE FUNCTION public.set_user_settings_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_user_settings_updated_at ON public.user_settings;
CREATE TRIGGER trg_user_settings_updated_at
  BEFORE UPDATE ON public.user_settings
  FOR EACH ROW
  EXECUTE FUNCTION public.set_user_settings_updated_at();

-- Enable RLS
ALTER TABLE public.user_settings ENABLE ROW LEVEL SECURITY;

-- RLS Policies
-- Users can read their own settings
DROP POLICY IF EXISTS "user_settings_select_own" ON public.user_settings;
CREATE POLICY "user_settings_select_own"
  ON public.user_settings
  FOR SELECT
  TO authenticated
  USING (user_id = auth.uid());

-- Users can insert their own settings
DROP POLICY IF EXISTS "user_settings_insert_own" ON public.user_settings;
CREATE POLICY "user_settings_insert_own"
  ON public.user_settings
  FOR INSERT
  TO authenticated
  WITH CHECK (user_id = auth.uid());

-- Users can update their own settings
DROP POLICY IF EXISTS "user_settings_update_own" ON public.user_settings;
CREATE POLICY "user_settings_update_own"
  ON public.user_settings
  FOR UPDATE
  TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

-- Users can delete their own settings (for account deletion)
DROP POLICY IF EXISTS "user_settings_delete_own" ON public.user_settings;
CREATE POLICY "user_settings_delete_own"
  ON public.user_settings
  FOR DELETE
  TO authenticated
  USING (user_id = auth.uid());

-- Default settings structure (as JSONB):
-- {
--   "theme": "dark" | "light",
--   "privacy": {
--     "activityVisibility": "private" | "coach" | "team" | "public",
--     "shareSessionTracks": true,
--     "shareHeartRate": false,
--     "hideStartLocation": false,
--     "privacyRadius": 100
--   },
--   "tracking": {
--     "speedUnit": "knots" | "kmh",
--     "distanceUnit": "km" | "nm",
--     "windUnit": "kn" | "ms",
--     "gpsSampleRate": 1 | 2 | 5,
--     "gpsAutoAdapt": true,
--     "smoothing": "none" | "low" | "medium",
--     "autoPause": true,
--     "autoPauseThreshold": 1.0
--   },
--   "devices": {
--     "backgroundTracking": true,
--     "lowDataMode": false
--   },
--   "notifications": {
--     "sessionStarted": true,
--     "sessionInvited": true,
--     "sessionEnded": true,
--     "coachMessage": true,
--     "weeklySummary": true,
--     "quietHoursStart": "22:00",
--     "quietHoursEnd": "07:00"
--   },
--   "coach": {
--     "defaultSessionTemplate": "",
--     "defaultCourseType": "windward_leeward",
--     "sessionSharing": "invite_only" | "link" | "team",
--     "showLiveRoster": true,
--     "autoEndSessionMinutes": 30
--   },
--   "integrations": {
--     "stravaConnected": false,
--     "stravaAutoSync": false
--   }
-- }

