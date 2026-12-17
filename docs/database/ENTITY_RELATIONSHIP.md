# Home Tutorly — Entity Relationship Diagrams (V1.0)

## 1. Identity, Roles & Profiles

```mermaid
erDiagram
    AUTH_USERS ||--|| PROFILES : "1:1 identity"
    PROFILES ||--o{ USER_ROLES : "multi-role"
    PROFILES ||--o{ ADMIN_PERMISSIONS : "admin capabilities"
    PROFILES ||--o| PARENT_PROFILES : "optional parent role"
    PROFILES ||--o| TEACHER_PROFILES : "optional teacher role"

    PARENT_PROFILES ||--o{ PARENT_ADDRESSES : "has addresses"
    PARENT_PROFILES ||--o| PARENT_PREFERENCES : "default prefs"

    TEACHER_PROFILES ||--o{ TEACHER_QUALIFICATIONS : "degrees"
    TEACHER_PROFILES ||--o{ TEACHER_EXPERIENCE : "history"
    TEACHER_PROFILES ||--o{ TEACHER_SUBJECTS : "teaches"
    TEACHER_PROFILES ||--o{ TEACHER_AVAILABILITY : "weekly slots"
    TEACHER_PROFILES ||--o{ TEACHER_DOCUMENTS : "verification files"
```

## 2. Requirements, Matching, Payments & Communication

```mermaid
erDiagram
    PARENT_PROFILES ||--o{ TUITION_REQUIREMENTS : "posts"
    PARENT_ADDRESSES ||--o{ TUITION_REQUIREMENTS : "at location"
    TUITION_REQUIREMENTS ||--o{ TUITION_SUBJECTS : "requires"
    TUITION_REQUIREMENTS ||--o| TUITION_PREFERENCES : "optional prefs"

    TUITION_REQUIREMENTS ||--o{ MATCHES : "generates"
    TEACHER_PROFILES ||--o{ MATCHES : "matched with"
    MATCHES ||--o{ MATCH_STATUS_HISTORY : "audits transitions"
    MATCHES ||--o| TEACHER_UNLOCKS : "contact unlock"

    PROFILES ||--o{ PAYMENT_ORDERS : "initiates"
    PAYMENT_ORDERS ||--o{ PAYMENT_TRANSACTIONS : "captures"
    PAYMENT_ORDERS ||--o| TEACHER_UNLOCKS : "funds unlock"
    PAYMENT_TRANSACTIONS ||--o{ REFUNDS : "may refund"

    MATCHES ||--o| CONVERSATIONS : "opens chat"
    CONVERSATIONS ||--o{ CONVERSATION_PARTICIPANTS : "members"
    CONVERSATIONS ||--o{ MESSAGES : "messages"
```
