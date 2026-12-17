# Home Tutorly — Supabase Storage Architecture (V1.0)

> **Security Principle:** All sensitive user documents must live in **private** buckets (`public = false`) and be accessed exclusively via short-lived **Signed URLs** (`createSignedUrl`) after RLS authorization.

---

## 1. Storage Buckets

| Bucket Name | Visibility | Purpose | Max File Size | Allowed MIME Types |
|---|---|---|---|---|
| `profile-avatars` | Private (or Signed URL) | User profile photos for Parents & Teachers | `2 MiB` | `image/jpeg`, `image/png`, `image/webp` |
| `teacher-documents` | **Private** | Government IDs, address proofs, background docs | `5 MiB` | `application/pdf`, `image/jpeg`, `image/png` |
| `qualification-certificates` | **Private** | Degree/diploma/teaching certificates | `5 MiB` | `application/pdf`, `image/jpeg`, `image/png` |
| `support-attachments` | **Private** | Optional screenshots/files on `support_tickets` | `5 MiB` | `image/jpeg`, `image/png`, `image/webp`, `application/pdf` |

---

## 2. Object Path Convention

All objects **must** be prefixed by the owning user's UUID so Storage RLS policies can validate ownership deterministically:

```text
profile-avatars/<user_id>/avatar.<ext>
teacher-documents/<user_id>/<document_id>.<ext>
qualification-certificates/<user_id>/<qualification_id>.<ext>
support-attachments/<user_id>/<ticket_id>/<filename>.<ext>
```

---

## 3. `storage.objects` RLS Policies

- **Upload (`INSERT`)**:
  - `bucket_id IN ('profile-avatars', 'teacher-documents', 'qualification-certificates', 'support-attachments')`
  - `(storage.foldername(name))[1] = auth.uid()::text`
  - For `teacher-documents` and `qualification-certificates`, user must hold `has_role('teacher')`.
- **Read (`SELECT`)**:
  - Owner (`(storage.foldername(name))[1] = auth.uid()::text`), OR
  - Authorized Admin (`public.has_admin_permission('teachers.verify')` for teacher docs/certificates; `public.has_admin_permission('support.manage')` for support attachments).
  - For `profile-avatars`: authenticated users may request signed URLs for approved/matched profiles via a controlled Edge Function/RPC.
- **Update / Delete (`UPDATE`, `DELETE`)**:
  - Owner can replace/delete their own avatar or `pending` documents; approved verification documents cannot be silently overwritten by the teacher without creating a new verification revision.
