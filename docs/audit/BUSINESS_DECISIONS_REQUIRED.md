# Home Tutorly — Business Decisions Required (V1.1)

> **Important:** None of the options below are implemented yet. Explicit stakeholder approval is required before writing migrations or Edge Function logic for these rules.

---

| # | Decision Area | Question | Proposed Options (For Approval) |
|---|---|---|---|
| **1** | **Registration Fees** | Are Parent and/or Teacher registrations free or paid? | **Option A (Recommended):** Free registration for both Parents & Teachers.<br>**Option B:** One-time Teacher onboarding/verification fee. |
| **2** | **Teacher Contact Unlock Pricing** | How is `teacher_unlocks` monetized? | **Option A:** Pay-per-unlock fee paid by Teacher or Parent.<br>**Option B:** Subscription/credit pack.<br>**Option C:** Free / Admin-mediated unlock at launch. |
| **3** | **Payment Gateway** | Which payment gateway will process orders, webhooks, and refunds? | **Option A (India-focused):** Razorpay.<br>**Option B (Global):** Stripe.<br>**Option C:** Cashfree / PhonePe. |
| **4** | **Refund Eligibility & Rules** | When are payments refundable? | **Option A (Recommended):** Refundable only for duplicate charges, failed unlocks, or within N days if no contact/session occurred.<br>**Option B:** Non-refundable lead unlocks. |
| **5** | **Matching Workflow** | Who initiates a match? | **Option A (Recommended):** Hybrid — system proposes candidates, Parent expresses interest (`parent_interested`), Teacher accepts (`teacher_accepted`).<br>**Option B:** Admin-curated matching only. |
| **6** | **Matching Algorithm Weights** | How should candidates be ranked? | **Option A (Recommended):** Hard filters (verified, active, subject, grade, radius) + weighted score (40% distance, 25% subject/grade match, 20% budget fit, 15% availability overlap). |
| **7** | **Parent & Teacher Preferences** | Which preference fields are required in `parent_preferences` / `tuition_preferences`? | **Option A:** Tutor gender preference, mode (`home` / `online` / `both`), preferred language, max distance km. |
| **8** | **Review Eligibility & Moderation** | Who can leave a review and when is it visible? | **Option A (Recommended):** Only `parent` or `teacher` on a match that reached `active` or `completed`, auto-published with Admin `reviews.moderate` hide capability.<br>**Option B:** Pre-moderated by Admin before publishing. |
| **9** | **Admin Permission Structure** | Which granular `permission_key` values are needed for `admin` vs `super_admin`? | **Option A (Recommended):** `users.manage`, `teachers.verify`, `matching.manage`, `payments.read`, `payments.refund`, `support.manage`, `reviews.moderate`, `roles.manage` (`super_admin` only). |
| **10** | **Phone OTP SMS Provider** | Which SMS provider will power Supabase Phone OTP? | **Option A:** Twilio.<br>**Option B:** MSG91 / AWS SNS. |
