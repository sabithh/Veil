-- HERE Feature — Status Whisper Profile Columns
-- Migration: 20260723_profile_whisper

alter table profiles
  add column if not exists status_whisper text default '',
  add column if not exists status_whisper_updated_at timestamptz default now();
