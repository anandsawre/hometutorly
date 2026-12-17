# Home Tutorly — Approved Business Decisions & Remaining Open Items (V1.2)

## 1. Explicitly Approved Business Decisions

| # | Area | Approved Decision | Architectural Impact |
|---|---|---|---|
| **1** | Parent Registration | **FREE** | No payment order required for Parent onboarding. |
| **2** | Teacher Registration | **FREE** | No payment order required for Teacher onboarding or verification. |
| **3** | Contact Unlock Payer | **Teacher pays** | `payment_orders.user_id` and `teacher_unlocks.teacher_id` must match `matches.teacher_id`. |
| **4** | Unlock Pricing Control | **Configurable by Super Admin** (not hardcoded) | Stored in `system_settings` (`'contact_unlock_pricing'`) in INR minor units (paise); snapshotted onto `payment_orders.amount_minor`. |
| **5** | Payment Gateway | **Razorpay (Proposed)** | Pending final gateway credentials, webhook secret, and merchant configuration approval. |

---

## 2. Unresolved Business Decisions (Do Not Invent Rules)

1. **Refund Eligibility & Window:** Under what conditions (e.g., invalid parent phone, duplicate charge, time window) is a Teacher eligible for a contact-unlock refund?
2. **Matching Workflow & Status Transitions:** Exact allowed transitions (e.g., whether Teacher expresses interest first or Parent invites Teacher first, and whether Admin approval is required before `contact_unlocked`).
3. **Matching Algorithm Weights:** Relative weights for distance, subject/grade fit, budget fit, and availability overlap.
4. **Parent & Teacher Preferences:** Exact fields required in `parent_preferences` and `tuition_preferences` (e.g., gender preference, online vs. home tuition).
5. **Review Eligibility & Moderation:** Whether reviews require `active`/`completed` match status and pre- vs. post-moderation.
6. **Phone OTP SMS Provider:** Twilio vs. MSG91 / AWS SNS configuration in Supabase Auth.
7. **Razorpay Production Credentials:** Live/Test Key ID, Key Secret, and Webhook Secret (stored only in Supabase Edge Function secrets, never in Flutter).
