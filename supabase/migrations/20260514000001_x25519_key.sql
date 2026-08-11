-- Add X25519 public key for static ECDH key agreement.
-- Separate from the Ed25519 signing key (public_key) — X25519 is for encryption,
-- Ed25519 is for signatures. Both are device-local; private keys never leave the device.
ALTER TABLE profiles
  ADD COLUMN IF NOT EXISTS x25519_public_key text;
