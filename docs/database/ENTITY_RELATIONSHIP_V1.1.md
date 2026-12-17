# Home Tutorly — Entity Relationship Diagrams (V1.1)

## 1. Identity, Roles & Profiles

```mermaid
erDiagram
    AUTH_USERS ||--|| PROFILES : "1:1 (email or phone)"
    PROFILES ||--o{ USER_ROLES : "multi-role (parent/teacher/admin/super_admin)"
    PROFILES ||--o{ ADMIN_PERMISSIONS : "admin capabilities"
    PROFILES ||--o| PARENT_PROFILES : "optional parent"
    PROFILES ||--o| TEACHER_PROFILES : "optional teacher"

    PARENT_PROFILES ||--o{ PARENT_ADDRESSES : "PostGIS geography"
    PARENT_PROFILES ||--o| PARENT_PREFERENCES : "optional prefs"

    TEACHER_PROFILES ||--o{ TEACHER_QUALIFICATIONS : "degrees"
    TEACHER_PROFILES ||--o{ TEACHER_EXPERIENCE : "work history"
    TEACHER_PROFILES ||--o{ TEACHER_SUBJECTS : "subjects & grades"
    TEACHER_PROFILES ||--o{ TEACHER_AVAILABILITY : "weekly slots"
    TEACHER_PROFILES ||--o{ TEACHER_DOCUMENTS : "private verification docs"
```

## 2. Requirements, Payments, Matching & Communication

```mermaid
erDiagram
    PARENT_PROFILES ||--o{ TUITION_REQUIREMENTS : "posts"
    PARENT_ADDRESSES ||--o{ TUITION_REQUIREMENTS : "at address"
    TUITION_REQUIREMENTS ||--o{ TUITION_SUBJECTS : "requires"
    TUITION_REQUIREMENTS ||--o| TUITION_PREFERENCES : "optional prefs"

    PROFILES ||--o{ PAYMENT_ORDERS : "creates"
    TUITION_REQUIREMENTS ||--o{ PAYMENT_ORDERS : "optional link"
    PAYMENT_ORDERS ||--o{ PAYMENT_TRANSACTIONS : "captures"
    PAYMENT_TRANSACTIONS ||--o{ REFUNDS : "refunds"

    TUITION_REQUIREMENTS ||--o{ MATCHES : "generates"
    TEACHER_PROFILES ||--o{ MATCHES : "matched (parent_id != teacher_id)"
    MATCHES ||--o{ MATCH_STATUS_HISTORY : "immutable audit"
    MATCHES ||--o| TEACHER_UNLOCKS : "contact unlock"
    PAYMENT_ORDERS ||--o| TEACHER_UNLOCKS : "funds unlock"

    MATCHES ||--o| CONVERSATIONS : "opens chat"
    CONVERSATIONS ||--o{ CONVERSATION_PARTICIPANTS : "members"
    CONVERSATIONS ||--o{ MESSAGES : "chat messages"
    MATCHES ||--o| REVIEWS : "verified review"
```
