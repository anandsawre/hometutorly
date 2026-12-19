// Home Tutorly — Deno Tests: enable-user-role Auth, Escalation Blocking, Provisioning & Idempotency

import { assertEquals } from '@std/assert';
import { handleEnableUserRole } from '../enable-user-role/handler.ts';
import type {
  AuthUserIdentity,
  ProvisionableProfileRow,
  RoleProvisioningRepository,
  SelfProvisionableRole,
} from '../_shared/supabase.ts';
import type { AppRole } from '../_shared/types.ts';
import { createStaticTokenVerifier } from './_mock_backend.ts';

class InMemoryRoleProvisioningRepo implements RoleProvisioningRepository {
  authUsers = new Map<string, AuthUserIdentity>();
  profiles = new Map<string, ProvisionableProfileRow>();
  activeRoles = new Map<string, Set<AppRole>>();
  revokedRoles = new Set<string>(); // `${userId}:${role}`
  teacherProfiles = new Set<string>();
  parentProfiles = new Set<string>();
  insertCalls = 0;

  async getAuthUserIdentity(userId: string): Promise<AuthUserIdentity | null> {
    return this.authUsers.get(userId) ?? null;
  }

  async getProvisionableProfile(userId: string): Promise<ProvisionableProfileRow | null> {
    return this.profiles.get(userId) ?? null;
  }

  async listActiveRoles(userId: string): Promise<AppRole[]> {
    return Array.from(this.activeRoles.get(userId) ?? []);
  }

  async hasRevokedRole(userId: string, role: SelfProvisionableRole): Promise<boolean> {
    return this.revokedRoles.has(`${userId}:${role}`);
  }

  async insertActiveRole(
    userId: string,
    role: SelfProvisionableRole,
  ): Promise<'inserted' | 'already_exists'> {
    this.insertCalls += 1;
    const set = this.activeRoles.get(userId) ?? new Set<AppRole>();
    if (set.has(role)) {
      return 'already_exists';
    }
    set.add(role);
    this.activeRoles.set(userId, set);
    return 'inserted';
  }

  async ensureDomainProfile(userId: string, role: SelfProvisionableRole): Promise<void> {
    if (role === 'teacher') {
      this.teacherProfiles.add(userId);
    } else {
      this.parentProfiles.add(userId);
    }
  }

  async setInitialActiveUserRoleIfNull(
    userId: string,
    role: SelfProvisionableRole,
  ): Promise<SelfProvisionableRole | null> {
    const profile = this.profiles.get(userId);
    if (!profile) return null;
    if (profile.active_user_role === null) {
      profile.active_user_role = role;
    }
    return profile.active_user_role;
  }

  async syncProfileOptionalDetails(
    userId: string,
    patch: { phone?: string | null; fullName?: string | null },
  ): Promise<void> {
    const profile = this.profiles.get(userId);
    if (!profile) return;
    if (patch.phone && profile.phone === null) {
      profile.phone = patch.phone;
    }
    if (patch.fullName && profile.full_name.trim().length === 0) {
      profile.full_name = patch.fullName;
    }
  }
}

const USER_ID = '11111111-1111-4111-8111-111111111111';

function seedConfirmedUser(
  repo: InMemoryRoleProvisioningRepo,
  overrides: Partial<AuthUserIdentity> & Partial<ProvisionableProfileRow> = {},
) {
  repo.authUsers.set(USER_ID, {
    userId: USER_ID,
    emailConfirmed: overrides.emailConfirmed ?? true,
    phoneConfirmed: overrides.phoneConfirmed ?? false,
    authPhone: overrides.authPhone ?? null,
    requestedRoleMeta: overrides.requestedRoleMeta ?? 'teacher',
    phoneMeta: overrides.phoneMeta ?? '+919876543210',
    fullNameMeta: overrides.fullNameMeta ?? 'Teacher Priya',
  });
  repo.profiles.set(USER_ID, {
    id: USER_ID,
    status: overrides.status ?? 'active',
    active_user_role: overrides.active_user_role ?? null,
    email: overrides.email ?? 'priya@example.com',
    phone: overrides.phone ?? null,
    full_name: overrides.full_name ?? 'Teacher Priya',
  });
}

function makeRequest(
  body: Record<string, unknown> | string = {},
  token: string | null = 'tok_user',
  method = 'POST',
): Request {
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
  };
  if (token !== null) {
    headers.Authorization = `Bearer ${token}`;
  }
  return new Request('https://edge.local/enable-user-role', {
    method,
    headers,
    ...(method === 'POST'
      ? { body: typeof body === 'string' ? body : JSON.stringify(body) }
      : {}),
  });
}

Deno.test('enable-user-role rejects unauthenticated and invalid JWT callers with 401', async () => {
  const repo = new InMemoryRoleProvisioningRepo();
  seedConfirmedUser(repo);

  const noAuth = await handleEnableUserRole(makeRequest({ role: 'teacher' }, null), {
    verifyToken: createStaticTokenVerifier({ tok_user: USER_ID }),
    repo,
  });
  assertEquals(noAuth.status, 401);

  const badJwt = await handleEnableUserRole(makeRequest({ role: 'teacher' }, 'bad_jwt'), {
    verifyToken: createStaticTokenVerifier({ tok_user: USER_ID }),
    repo,
  });
  assertEquals(badJwt.status, 401);
  assertEquals(repo.insertCalls, 0);
});

Deno.test('enable-user-role handles OPTIONS preflight and rejects non-POST methods', async () => {
  const repo = new InMemoryRoleProvisioningRepo();
  const optRes = await handleEnableUserRole(makeRequest({}, null, 'OPTIONS'), {
    verifyToken: createStaticTokenVerifier({ tok_user: USER_ID }),
    repo,
  });
  assertEquals(optRes.status, 204);

  const getRes = await handleEnableUserRole(makeRequest({}, 'tok_user', 'GET'), {
    verifyToken: createStaticTokenVerifier({ tok_user: USER_ID }),
    repo,
  });
  assertEquals(getRes.status, 405);
});

Deno.test('enable-user-role blocks privileged fields and admin/super_admin escalation attempts', async () => {
  const repo = new InMemoryRoleProvisioningRepo();
  seedConfirmedUser(repo, { requestedRoleMeta: 'parent' });
  const deps = { verifyToken: createStaticTokenVerifier({ tok_user: USER_ID }), repo };

  for (const fieldPayload of [
    { role: 'teacher', user_id: '22222222-2222-4222-8222-222222222222' },
    { role: 'teacher', verification_status: 'approved' },
    { role: 'teacher', granted_by: '99999999-9999-4999-8999-999999999999' },
    { role: 'teacher', status: 'active' },
  ]) {
    const res = await handleEnableUserRole(makeRequest(fieldPayload), deps);
    assertEquals(res.status, 400);
    const json = await res.json();
    assertEquals(json.error.code, 'CLIENT_FIELD_FORBIDDEN');
  }

  for (const badRole of ['admin', 'super_admin']) {
    const res = await handleEnableUserRole(makeRequest({ role: badRole }), deps);
    assertEquals(res.status, 403);
    const json = await res.json();
    assertEquals(json.error.code, 'FORBIDDEN_ROLE');
  }

  // Also reject privilege escalation injected into signup user_metadata when body is empty
  repo.authUsers.get(USER_ID)!.requestedRoleMeta = 'super_admin';
  const metaEscRes = await handleEnableUserRole(makeRequest({}), deps);
  assertEquals(metaEscRes.status, 403);
  const metaEscJson = await metaEscRes.json();
  assertEquals(metaEscJson.error.code, 'FORBIDDEN_ROLE');
  assertEquals(repo.insertCalls, 0);
});

Deno.test('enable-user-role blocks suspended, unconfirmed, admin-role, and revoked-role users', async () => {
  const repo = new InMemoryRoleProvisioningRepo();
  const deps = { verifyToken: createStaticTokenVerifier({ tok_user: USER_ID }), repo };

  // Unconfirmed contact
  seedConfirmedUser(repo, { emailConfirmed: false, phoneConfirmed: false });
  const unconfirmedRes = await handleEnableUserRole(makeRequest({ role: 'teacher' }), deps);
  assertEquals(unconfirmedRes.status, 403);
  assertEquals((await unconfirmedRes.json()).error.code, 'CONTACT_NOT_VERIFIED');

  // Suspended user
  seedConfirmedUser(repo, { status: 'suspended' });
  const suspendedRes = await handleEnableUserRole(makeRequest({ role: 'teacher' }), deps);
  assertEquals(suspendedRes.status, 403);
  assertEquals((await suspendedRes.json()).error.code, 'ACCOUNT_INACTIVE');

  // Privileged admin account cannot self-provision parent/teacher
  seedConfirmedUser(repo, { status: 'active' });
  repo.activeRoles.set(USER_ID, new Set(['admin']));
  const adminRes = await handleEnableUserRole(makeRequest({ role: 'teacher' }), deps);
  assertEquals(adminRes.status, 403);
  assertEquals((await adminRes.json()).error.code, 'ADMIN_ACCOUNT_RESTRICTED');

  // Previously revoked role cannot be self-reinstated
  repo.activeRoles.delete(USER_ID);
  repo.revokedRoles.add(`${USER_ID}:teacher`);
  const revokedRes = await handleEnableUserRole(makeRequest({ role: 'teacher' }), deps);
  assertEquals(revokedRes.status, 403);
  assertEquals((await revokedRes.json()).error.code, 'ROLE_REVOKED');
  assertEquals(repo.insertCalls, 0);
});

Deno.test('enable-user-role provisions teacher from registration metadata and initializes teacher_profiles', async () => {
  const repo = new InMemoryRoleProvisioningRepo();
  seedConfirmedUser(repo, {
    requestedRoleMeta: 'teacher',
    phoneMeta: '+919876543210',
    phone: null,
  });

  // Empty JSON simulates automatic post-confirmation login provisioning using auth metadata
  const res = await handleEnableUserRole(makeRequest({}), {
    verifyToken: createStaticTokenVerifier({ tok_user: USER_ID }),
    repo,
  });

  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals(body, {
    ok: true,
    role: 'teacher',
    provisioned: true,
    already_assigned: false,
    profile_initialized: true,
    active_user_role: 'teacher',
  });
  assertEquals(repo.activeRoles.get(USER_ID)?.has('teacher'), true);
  assertEquals(repo.teacherProfiles.has(USER_ID), true);
  assertEquals(repo.profiles.get(USER_ID)?.active_user_role, 'teacher');
  assertEquals(repo.profiles.get(USER_ID)?.phone, '+919876543210');

  // Idempotent replay / double call
  const secondRes = await handleEnableUserRole(makeRequest({ role: 'teacher' }), {
    verifyToken: createStaticTokenVerifier({ tok_user: USER_ID }),
    repo,
  });
  assertEquals(secondRes.status, 200);
  const secondBody = await secondRes.json();
  assertEquals(secondBody.provisioned, false);
  assertEquals(secondBody.already_assigned, true);
  assertEquals(repo.insertCalls, 1);
});

Deno.test('enable-user-role provisions parent and preserves existing/dual-role active_user_role behavior', async () => {
  const repo = new InMemoryRoleProvisioningRepo();
  seedConfirmedUser(repo, {
    requestedRoleMeta: 'parent',
    fullNameMeta: 'Parent Asha',
  });

  const parentRes = await handleEnableUserRole(makeRequest({}), {
    verifyToken: createStaticTokenVerifier({ tok_user: USER_ID }),
    repo,
  });
  assertEquals(parentRes.status, 200);
  const parentBody = await parentRes.json();
  assertEquals(parentBody.role, 'parent');
  assertEquals(parentBody.provisioned, true);
  assertEquals(parentBody.active_user_role, 'parent');
  assertEquals(repo.parentProfiles.has(USER_ID), true);

  // Dual-role account with active_user_role=null stays null on idempotent calls
  repo.activeRoles.get(USER_ID)?.add('teacher');
  repo.teacherProfiles.add(USER_ID);
  repo.profiles.get(USER_ID)!.active_user_role = null;

  const dualRes = await handleEnableUserRole(makeRequest({ role: 'parent' }), {
    verifyToken: createStaticTokenVerifier({ tok_user: USER_ID }),
    repo,
  });
  assertEquals(dualRes.status, 200);
  const dualBody = await dualRes.json();
  assertEquals(dualBody.already_assigned, true);
  assertEquals(dualBody.active_user_role, null);
});
