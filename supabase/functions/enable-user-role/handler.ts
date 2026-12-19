// Home Tutorly — enable-user-role Handler (Pure Dependency-Injected Business Logic)
//
// Safely provisions non-privileged onboarding roles ('parent' | 'teacher') via
// server-side service_role writes while preserving RLS, preventing self-escalation
// to 'admin' | 'super_admin', blocking suspended/unconfirmed/revoked users, and
// keeping dual-role accounts intact.

import { authenticateUser } from '../_shared/auth.ts';
import {
  errorResponse,
  handlePreflightOrMethod,
  jsonResponse,
} from '../_shared/http.ts';
import { logSecurityEvent } from '../_shared/logger.ts';
import type {
  RoleProvisioningRepository,
  SelfProvisionableRole,
  TokenVerifier,
} from '../_shared/supabase.ts';

export interface EnableUserRoleDeps {
  verifyToken: TokenVerifier;
  repo: RoleProvisioningRepository;
}

const ALLOWED_SELF_ROLES = new Set<string>(['parent', 'teacher']);
const PRIVILEGED_ROLES = new Set<string>(['admin', 'super_admin']);
const E164_PHONE_REGEX = /^\+[1-9][0-9]{6,14}$/;
const FORBIDDEN_CLIENT_FIELDS = [
  'user_id',
  'granted_by',
  'granted_at',
  'revoked_at',
  'status',
  'verification_status',
  'verified_at',
  'verified_by',
  'roles',
  'admin_permissions',
  'active_user_role',
];

async function parseOptionalJsonObject(
  req: Request,
): Promise<
  { ok: true; data: Record<string, unknown> } | { ok: false; response: Response }
> {
  let rawText: string;
  try {
    rawText = await req.text();
  } catch {
    return {
      ok: false,
      response: errorResponse(400, 'INVALID_BODY', 'Unable to read request body'),
    };
  }

  if (!rawText.trim()) {
    return { ok: true, data: {} };
  }

  try {
    const parsed: unknown = JSON.parse(rawText);
    if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) {
      return {
        ok: false,
        response: errorResponse(
          400,
          'INVALID_JSON_OBJECT',
          'Request body must be a JSON object',
        ),
      };
    }
    return { ok: true, data: parsed as Record<string, unknown> };
  } catch {
    return {
      ok: false,
      response: errorResponse(400, 'INVALID_JSON', 'Malformed JSON request body'),
    };
  }
}

function normalizeOptionalString(value: unknown): string | null {
  if (typeof value !== 'string') {
    return null;
  }
  const trimmed = value.trim();
  return trimmed.length > 0 ? trimmed : null;
}

export async function handleEnableUserRole(
  req: Request,
  deps: EnableUserRoleDeps,
): Promise<Response> {
  const preflight = handlePreflightOrMethod(req, 'POST');
  if (preflight) return preflight;

  const authResult = await authenticateUser(req, deps.verifyToken);
  if (!authResult.ok) return authResult.response;
  const userId = authResult.principal.userId;

  const bodyResult = await parseOptionalJsonObject(req);
  if (!bodyResult.ok) return bodyResult.response;
  const body = bodyResult.data;

  for (const field of FORBIDDEN_CLIENT_FIELDS) {
    if (field in body && body[field] !== undefined) {
      logSecurityEvent('enable_role_client_override_rejected', 'warn', {
        user_id: userId,
        field,
      });
      return errorResponse(
        400,
        'CLIENT_FIELD_FORBIDDEN',
        `Client cannot supply server-authoritative field '${field}'`,
      );
    }
  }

  const bodyRoleRaw = normalizeOptionalString(body.role);
  const bodyRequestedRoleRaw = normalizeOptionalString(body.requested_role);

  if (body.role !== undefined && bodyRoleRaw === null) {
    return errorResponse(400, 'INVALID_ROLE', 'Requested role must be parent or teacher');
  }
  if (body.requested_role !== undefined && bodyRequestedRoleRaw === null) {
    return errorResponse(400, 'INVALID_ROLE', 'Requested role must be parent or teacher');
  }
  if (
    bodyRoleRaw !== null &&
    bodyRequestedRoleRaw !== null &&
    bodyRoleRaw.toLowerCase() !== bodyRequestedRoleRaw.toLowerCase()
  ) {
    return errorResponse(400, 'ROLE_MISMATCH', 'Conflicting role fields in request body');
  }

  const explicitClientRole = bodyRoleRaw ?? bodyRequestedRoleRaw;

  try {
    const authIdentity = await deps.repo.getAuthUserIdentity(userId);
    if (!authIdentity) {
      return errorResponse(401, 'UNAUTHORIZED', 'Authenticated user identity not found');
    }

    if (!authIdentity.emailConfirmed && !authIdentity.phoneConfirmed) {
      logSecurityEvent('enable_role_unconfirmed_contact_rejected', 'warn', {
        user_id: userId,
      });
      return errorResponse(
        403,
        'CONTACT_NOT_VERIFIED',
        'Verify your email or phone before provisioning an onboarding role',
      );
    }

    const profile = await deps.repo.getProvisionableProfile(userId);
    if (!profile) {
      return errorResponse(403, 'PROFILE_NOT_FOUND', 'User profile record does not exist');
    }
    if (profile.status !== 'active') {
      logSecurityEvent('enable_role_inactive_profile_rejected', 'warn', {
        user_id: userId,
        status: profile.status,
      });
      return errorResponse(
        403,
        'ACCOUNT_INACTIVE',
        'Account is suspended or inactive',
      );
    }

    const metaRoleRaw = normalizeOptionalString(authIdentity.requestedRoleMeta);
    const chosenRoleRaw = (explicitClientRole ?? metaRoleRaw)?.toLowerCase() ?? null;

    if (!chosenRoleRaw) {
      return errorResponse(
        400,
        'ROLE_REQUIRED',
        'A requested onboarding role (parent or teacher) is required',
      );
    }

    if (PRIVILEGED_ROLES.has(chosenRoleRaw)) {
      logSecurityEvent('enable_role_privilege_escalation_blocked', 'error', {
        user_id: userId,
        attempted_role: chosenRoleRaw,
      });
      return errorResponse(
        403,
        'FORBIDDEN_ROLE',
        'Privileged roles cannot be self-assigned and require Super Admin approval',
      );
    }

    if (!ALLOWED_SELF_ROLES.has(chosenRoleRaw)) {
      return errorResponse(
        400,
        'INVALID_ROLE',
        'Only parent or teacher roles can be provisioned through self-service onboarding',
      );
    }

    const targetRole = chosenRoleRaw as SelfProvisionableRole;
    const activeRoles = await deps.repo.listActiveRoles(userId);

    if (activeRoles.includes('admin') || activeRoles.includes('super_admin')) {
      logSecurityEvent('enable_role_admin_account_blocked', 'warn', {
        user_id: userId,
        target_role: targetRole,
      });
      return errorResponse(
        403,
        'ADMIN_ACCOUNT_RESTRICTED',
        'Administrator accounts must have user roles managed by Super Admin',
      );
    }

    const activeUserAppRoles = activeRoles.filter(
      (role): role is SelfProvisionableRole => role === 'parent' || role === 'teacher',
    );

    if (activeRoles.includes(targetRole)) {
      await deps.repo.ensureDomainProfile(userId, targetRole);
      let activeUserRole = profile.active_user_role;
      if (activeUserRole === null && activeUserAppRoles.length === 1) {
        activeUserRole = await deps.repo.setInitialActiveUserRoleIfNull(userId, targetRole);
      }

      return jsonResponse(200, {
        ok: true,
        role: targetRole,
        provisioned: false,
        already_assigned: true,
        profile_initialized: true,
        active_user_role: activeUserRole,
      });
    }

    const revoked = await deps.repo.hasRevokedRole(userId, targetRole);
    if (revoked) {
      logSecurityEvent('enable_role_revoked_role_blocked', 'warn', {
        user_id: userId,
        target_role: targetRole,
      });
      return errorResponse(
        403,
        'ROLE_REVOKED',
        'This role was previously revoked and cannot be self-reinstated',
      );
    }

    const insertResult = await deps.repo.insertActiveRole(userId, targetRole);
    await deps.repo.ensureDomainProfile(userId, targetRole);

    const candidatePhone =
      authIdentity.authPhone ?? normalizeOptionalString(authIdentity.phoneMeta);
    const validPhone =
      candidatePhone && E164_PHONE_REGEX.test(candidatePhone) ? candidatePhone : null;
    const candidateName = normalizeOptionalString(authIdentity.fullNameMeta);
    await deps.repo.syncProfileOptionalDetails(userId, {
      phone: profile.phone === null ? validPhone : null,
      fullName: profile.full_name.trim().length === 0 ? candidateName : null,
    });

    let activeUserRole = profile.active_user_role;
    if (activeUserAppRoles.length === 0 && activeUserRole === null) {
      activeUserRole = await deps.repo.setInitialActiveUserRoleIfNull(userId, targetRole);
    }

    const provisioned = insertResult === 'inserted';
    logSecurityEvent('enable_role_provisioned', 'info', {
      user_id: userId,
      role: targetRole,
      provisioned,
      prior_user_roles_count: activeUserAppRoles.length,
    });

    return jsonResponse(200, {
      ok: true,
      role: targetRole,
      provisioned,
      already_assigned: !provisioned,
      profile_initialized: true,
      active_user_role: activeUserRole,
    });
  } catch (err) {
    logSecurityEvent('enable_role_internal_error', 'error', {
      user_id: userId,
      message: err instanceof Error ? err.message : 'Unexpected role provisioning error',
    });
    return errorResponse(500, 'INTERNAL_ERROR', 'Unable to provision onboarding role right now');
  }
}
