// Home Tutorly — Shared Caller Authentication & Authorization Helpers

import { extractBearerToken, errorResponse } from './http.ts';
import type { AuthPrincipal, PaymentBackendRepository, TokenVerifier } from './supabase.ts';
import type { AdminPermissionKey } from './types.ts';

export async function authenticateUser(
  req: Request,
  verifyToken: TokenVerifier,
): Promise<{ ok: true; principal: AuthPrincipal; token: string } | { ok: false; response: Response }> {
  const token = extractBearerToken(req);
  if (!token) {
    return {
      ok: false,
      response: errorResponse(401, 'UNAUTHORIZED', 'Missing Authorization Bearer token'),
    };
  }

  const principal = await verifyToken(token);
  if (!principal) {
    return {
      ok: false,
      response: errorResponse(401, 'UNAUTHORIZED', 'Invalid or expired authentication token'),
    };
  }

  return { ok: true, principal, token };
}

export async function requireActiveProfile(
  repo: PaymentBackendRepository,
  userId: string,
): Promise<Response | null> {
  const profile = await repo.getProfile(userId);
  if (!profile) {
    return errorResponse(403, 'PROFILE_NOT_FOUND', 'User profile record does not exist');
  }
  if (profile.status !== 'active') {
    return errorResponse(403, 'ACCOUNT_INACTIVE', 'Account is suspended or inactive');
  }
  return null;
}

export async function requireApprovedTeacher(
  repo: PaymentBackendRepository,
  userId: string,
): Promise<Response | null> {
  const inactiveResp = await requireActiveProfile(repo, userId);
  if (inactiveResp) return inactiveResp;

  const isTeacher = await repo.hasActiveRole(userId, 'teacher');
  if (!isTeacher) {
    return errorResponse(403, 'TEACHER_ROLE_REQUIRED', 'Active teacher role is required');
  }

  const teacherProfile = await repo.getTeacherProfile(userId);
  if (!teacherProfile || teacherProfile.verification_status !== 'approved') {
    return errorResponse(
      403,
      'TEACHER_NOT_APPROVED',
      'Approved teacher verification status is required before unlocking parent contact',
    );
  }

  return null;
}

export async function requireAdminPermission(
  repo: PaymentBackendRepository,
  userId: string,
  permission: AdminPermissionKey,
): Promise<Response | null> {
  const inactiveResp = await requireActiveProfile(repo, userId);
  if (inactiveResp) return inactiveResp;

  const isSuperAdmin = await repo.hasActiveRole(userId, 'super_admin');
  const isAdmin = isSuperAdmin || (await repo.hasActiveRole(userId, 'admin'));
  if (!isAdmin) {
    return errorResponse(403, 'ADMIN_ROLE_REQUIRED', 'Active administrator role is required');
  }

  if (isSuperAdmin) {
    return null;
  }

  const hasPermission = await repo.hasAdminPermission(userId, permission);
  if (!hasPermission) {
    return errorResponse(
      403,
      'ADMIN_PERMISSION_REQUIRED',
      `Administrator permission '${permission}' is required`,
    );
  }

  return null;
}
