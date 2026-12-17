# Home Tutorly — Entity Relationship Diagrams (V1.2)

## 1. Composite Ownership & Razorpay Unlock Flow

```mermaid
erDiagram
    PARENT_PROFILES ||--o{ PARENT_ADDRESSES : "owns"
    PARENT_ADDRESSES ||--o{ TUITION_REQUIREMENTS : "FK (address_id, parent_id)"
    TUITION_REQUIREMENTS ||--o{ MATCHES : "FK (requirement_id, parent_id)"
    TEACHER_PROFILES ||--o{ MATCHES : "matched teacher"

    MATCHES ||--o{ PAYMENT_ORDERS : "unlock order for match"
    TEACHER_PROFILES ||--o{ PAYMENT_ORDERS : "paying teacher (user_id)"
    PAYMENT_ORDERS ||--o{ PAYMENT_TRANSACTIONS : "Razorpay capture"
    PAYMENT_TRANSACTIONS ||--o{ REFUNDS : "bounded by captured amount"

    MATCHES ||--o| TEACHER_UNLOCKS : "FK (match_id, teacher_id)"
    PAYMENT_ORDERS ||--|| TEACHER_UNLOCKS : "FK (payment_order_id, teacher_id, purpose)"
    SYSTEM_SETTINGS ||--o{ PAYMENT_ORDERS : "snapshots unlock price"
```
