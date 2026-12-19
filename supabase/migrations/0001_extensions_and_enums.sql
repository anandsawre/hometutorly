-- Home Tutorly — Migration 0001: Extensions and Shared PostgreSQL Enums
-- Source: DATABASE_SCHEMA_V1.6.3.md §1–§2
-- Production-safe: pgTAP is intentionally excluded from 0001-0007 Production migrations;
-- see supabase/dev/enable_pgtap.sql for local/development pgTAP test setup.

CREATE SCHEMA IF NOT EXISTS extensions;

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS postgis WITH SCHEMA extensions;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_type t
    JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'app_role'
  ) THEN
    CREATE TYPE public.app_role AS ENUM ('parent', 'teacher', 'admin', 'super_admin');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_type t
    JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'account_status'
  ) THEN
    CREATE TYPE public.account_status AS ENUM ('active', 'suspended', 'pending_verification', 'deactivated');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_type t
    JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'verification_status'
  ) THEN
    CREATE TYPE public.verification_status AS ENUM ('unsubmitted', 'pending', 'approved', 'rejected', 'resubmission_required');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_type t
    JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'requirement_status'
  ) THEN
    CREATE TYPE public.requirement_status AS ENUM ('draft', 'open', 'matched', 'paused', 'closed');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_type t
    JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'match_status'
  ) THEN
    CREATE TYPE public.match_status AS ENUM (
      'proposed',
      'parent_interested',
      'teacher_accepted',
      'contact_unlocked',
      'active',
      'rejected',
      'cancelled',
      'completed'
    );
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_type t
    JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'payment_status'
  ) THEN
    CREATE TYPE public.payment_status AS ENUM (
      'created',
      'pending',
      'authorized',
      'captured',
      'failed',
      'refunded',
      'partially_refunded'
    );
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_type t
    JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'refund_status'
  ) THEN
    CREATE TYPE public.refund_status AS ENUM ('requested', 'processing', 'succeeded', 'failed');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_type t
    JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'ticket_status'
  ) THEN
    CREATE TYPE public.ticket_status AS ENUM ('open', 'in_progress', 'waiting_on_user', 'resolved', 'closed');
  END IF;
END
$$;
