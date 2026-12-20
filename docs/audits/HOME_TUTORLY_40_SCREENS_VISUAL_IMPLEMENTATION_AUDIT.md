# Home Tutorly — 40 Screens Reference-to-Actual UI Verification Audit

**Date:** 2026-12-20  
**Scope:** Strictly read-only visual implementation audit mapping all **40 original reference images** (Refs 01–40) in `.user_uploaded/` to the actual Flutter source files, routes, and prior QA state inside `apps/user_app`. No source code, routes, Supabase objects, or Git commits were modified.

---

## 1. Environment & Verification Limitations

- **Available Flutter devices (`flutter devices --machine`):** Windows (`windows-x64`), Chrome (`web-javascript`), Edge (`web-javascript`).
- **Android emulator / physical device:** **Not connected.** Live Android screenshots could not be captured during this audit pass.
- **Screenshot state on disk:** Prior QA screenshots under `docs/visual-qa/` were deleted in earlier commits per user instruction, so this audit relies on direct inspection of actual Dart source code, route wiring, and prior verified QA results recorded in Phases 1, 2, 3, 3H, 3I, and 3J.
- **Strict honesty rule:** No screen is marked `MATCH` solely because a Dart file or route exists. Screens that intentionally show honest empty/unavailable states (due to missing frozen V1.6.3 tables or pending C-01/C-02/C-05 rules) or still use older Phase 3B/3E layouts are honestly scored **`PARTIAL`** or **`NOT MATCH`**.

---

## 2. Executive Summary (40 Reference Screens)

| Status | Count | Percentage |
|--------|------:|-----------:|
| **MATCH** | 5 | 12.5% |
| **PARTIAL** | 18 | 45.0% |
| **NOT MATCH** | 17 | 42.5% |
| **NOT VERIFIED** | 0 | 0.0% |
| **Total** | **40** | **100.0%** |

> **Full visual parity (`MATCH` only):** **12.5% (5/40)**  
> **MATCH + PARTIAL (redesigned or closely aligned shells):** **57.5% (23/40)**  
> **Primary reason for `NOT MATCH` (17 screens):** Either (a) still using older Phase 3B/3E functional UI layouts (`Requirement Details`, `Chat`, `Notifications`, `My Profile`, `Settings`, `Support Tickets`, `Reviews`), or (b) intentionally rendering honest empty/unavailable states because required tables do not exist in the frozen V1.6.3 30-table schema (`Active Tuition`, `Attendance`, `Schedule`, `Fee History`, `Learning Progress`, `My Children`, `Edit Child`).

---

## 3. Complete 40-Screen Mapping & Audit Table

### Phase 1 — App Entry & Onboarding (Refs 01–04)
| Ref | Screen Name | Reference Image | Flutter File | Route | Status | Findings |
|----:|-------------|-----------------|--------------|-------|--------|----------|
| 01 | Splash / Brand Intro | `media_1797747600837_45e3c9ee.jpg` | `features/authentication/presentation/splash_screen.dart` | `/splash` | **MATCH** | Native logo lockup, hero image, pink bottom wave, 4 feature pills, dots; visually verified in Phase 1 QA (`e43987f`). |
| 02 | Onboarding 1 — Find Tutor | `media_1797747600854_ded26f48.jpg` | `features/authentication/presentation/onboarding_screen.dart` | `/onboarding-intro` | **MATCH** | Uses user-supplied `onboarding_1_hero.png`, pink highlight, 3 feature columns, dots, `Next →`. |
| 03 | Onboarding 2 — Safe & Trusted | `media_1797747600914_ace31392.jpg` | `features/authentication/presentation/onboarding_screen.dart` | `/onboarding-intro?page=1` | **MATCH** | Uses transparent cutout `onboarding_2_hero.png`, shield badge, 3 highlights, dots, `Next →`. |
| 04 | Account Role Selection | `media_1797747600910_77ea499c.jpg` | `features/authentication/presentation/welcome_screen.dart` | `/welcome` | **MATCH** | Parent (`onboarding_1_hero.png`) & Teacher (`female_teacher_books.png`) cards, pink selected border, `Continue →`. |

### Phase 2 — Parent Auth & Payment (Refs 05–08)
| Ref | Screen Name | Reference Image | Flutter File | Route | Status | Findings |
|----:|-------------|-----------------|--------------|-------|--------|----------|
| 05 | Parent Login | `media_1797767015962_ae533be5.jpg` | `features/authentication/presentation/sign_in_screen.dart` | `/sign-in` | **PARTIAL** | Visually inspected in Phase 2 (`505ac1a`). Split hero & rounded fields match; intentionally omits Google button (OAuth unconfigured) and adds Email/Phone OTP toggle. |
| 06 | Create Parent Account | `media_1797767016089_eac0332c.jpg` | `features/authentication/presentation/register_screen.dart` | `/register` | **PARTIAL** | Visually inspected in Phase 2. Matches hero & `+91 ` field; omits Google button and adds Confirm Password + free/verification notice. |
| 07 | Parent Payment | `media_1797767016117_237796d1.jpg` | `features/parent/presentation/parent_payment_screen.dart` | `/parent/payment` | **PARTIAL** | Matches checkout shell & vector wallet illustration; intentionally removes hardcoded ₹49 & method radios (Parent registration is FREE). |
| 08 | Payment Success | `media_1797767016130_2b71d7d1.jpg` | `features/parent/presentation/payment_success_screen.dart` | `/parent/payment/success` | **MATCH** | Visually inspected at `360×800` & `393×852`. Green scalloped seal, Transaction Details, What's Next, both CTAs fit cleanly; strictly backend-gated. |

### Phase 3 — Parent Dashboard, Discovery & Requirement Wizard (Refs 09–16)
| Ref | Screen Name | Reference Image | Flutter File | Route | Status | Findings |
|----:|-------------|-----------------|--------------|-------|--------|----------|
| 09 | Parent Home Dashboard | `media_1797768526685_26da2b45.jpg` | `features/parent/presentation/parent_home_screen.dart` | `/parent` | **PARTIAL** | Native greeting, location pill, search, pink hero banner, 4 quick actions, 4 activity tiles, real tutor previews. Uses monogram avatars instead of sample photos; omits hardcoded counts/prices. |
| 10 | Matched Tutors | `media_1797768527000_7dfb4dc3.jpg` | `features/parent/presentation/parent_matches_screen.dart` | `/parent/matches` | **PARTIAL** | Matches count header, filter/sort/compare pills, checkboxes, Chat/View Match, sticky compare bar. Omits fake "Best Match" badge; monogram avatars. |
| 11 | Tutor Public Profile | `media_1797768527065_93111736.jpg` | `features/parent/presentation/parent_teacher_detail_screen.dart` | `/parent/find-teachers/:teacherId` | **PARTIAL** | Portfolio header, snapshot strip, availability, tabbed Reviews/Qualification/Experience/Documents, Chat/Call/Request buttons. Omits fake intro video & keeps Documents private. |
| 12 | Tutor Comparison | `media_1797768526737_3cff1e5a.jpg` | `features/parent/presentation/parent_compare_tutors_screen.dart` | `/parent/compare-tutors` | **PARTIAL** | Responsive neutral `DataTable` up to 3 tutors. Intentionally omits fake "Best Match" crown & recommendation card. |
| 13 | Saved Tutors | `media_1797768527132_e7640eab.jpg` | `features/parent/presentation/parent_saved_tutors_screen.dart` | `/parent/saved-tutors` | **PARTIAL** | Search, subject chips, heart toggle, empty state. Session-only shortlist (no `saved_tutors` DB table). |
| 14 | Requirement Wizard Step 1 | `media_1797768527208_f1b81eb0.jpg` | `features/parent/presentation/parent_requirement_wizard_screen.dart` | `/parent/requirements/new` | **PARTIAL** | Functional 6-step wizard preserved; still uses `AppCard` stepper instead of Ref 14 illustrated 4-step header. |
| 15 | Requirement Wizard Schedule | `media_1797768527260_b35c2da0.jpg` | `features/parent/presentation/parent_requirement_wizard_screen.dart` | `/parent/requirements/new` | **PARTIAL** | Added Morning/Afternoon/Evening quick-pick chips; still uses 6-step `AppCard` shell. |
| 16 | Requirement Wizard Location | `media_1797768527274_1bedad8a.jpg` | `features/parent/presentation/parent_requirement_wizard_screen.dart` | `/parent/requirements/new` | **PARTIAL** | Added stylized `Phase3LocationMapPreview` + `2/5/10/15 km` visual radius chips; no live Maps SDK key. |

### Phase 3H — Parent Requirement Lifecycle (Refs 17–24)
| Ref | Screen Name | Reference Image | Flutter File | Route | Status | Findings |
|----:|-------------|-----------------|--------------|-------|--------|----------|
| 17 | Review & Submit Requirement | `media_1797770311647_91693fd0.jpg` | `features/parent/presentation/parent_requirement_wizard_screen.dart` | `/parent/requirements/new` | **PARTIAL** | Added explicit `"Free to Post — ₹0 Registration Fee"` banner (rejected ₹49 fee); uses wizard card layout. |
| 18 | My Requirements | `media_1797770311862_5e4fa1e8.jpg` | `features/parent/presentation/parent_requirements_screen.dart` | `/parent/requirements` | **PARTIAL** | Redesigned cards, status filter pills with counts, full-card tap, View Details & View Matches. Omits fake message/saved counts. |
| 19 | Requirement Details | `media_1797770311918_d8bde9aa.jpg` | `features/parent/presentation/parent_requirement_detail_screen.dart` | `/parent/requirements/:reqId` | **NOT MATCH** | Still uses older Phase 3B `AppCard` layout; lacks Ref 19 tabbed `Details / Matched Tutors / Messages / Activity` UI. |
| 20 | Request to Connect | `media_1797770312036_5c5435d9.jpg` | `features/parent/presentation/parent_request_connect_screen.dart` | `/parent/connect/:teacherId` | **PARTIAL** | Clean tutor card, 300-char composer, next steps; `Send Request` disabled pending C-02. |
| 21 | Request Sent Confirmation | `media_1797770312032_b7a2b5fc.jpg` | `features/parent/presentation/parent_request_sent_screen.dart` | `/parent/request-sent` | **PARTIAL** | Clean confirmation layout strictly gated on real `ConfirmedConnectRequest`; omits unapproved stepper timeline. |
| 22 | Messages & Chat | `media_1797770312154_eeddc604.jpg` | `features/communication/presentation/conversation_chat_screen.dart` | `/parent/messages/:conversationId` | **NOT MATCH** | Preserves Phase 3E functional Realtime chat; lacks Ref 22 pink header banner, quick action pills & presence UI. |
| 23 | My Matches | `media_1797770312210_6a72ef01.jpg` | `features/parent/presentation/parent_matches_screen.dart` | `/parent/matches` | **PARTIAL** | Shares redesigned `ParentMatchesScreen`; lacks Ref 23 summary-stats strip & `Confirmed / Completed` segmented tabs. |
| 24 | Active Tuition | `media_1797770312215_24b5af1b.jpg` | `features/parent/presentation/parent_active_tuition_screen.dart` | `/parent/active-tuition` | **NOT MATCH** | Honest active-match cards + unavailable rows only (no attendance/progress/fee/material tables in V1.6.3). |

### Phase 3I — Parent Account, Children & Tuition Ops (Refs 25–32)
| Ref | Screen Name | Reference Image | Flutter File | Route | Status | Findings |
|----:|-------------|-----------------|--------------|-------|--------|----------|
| 25 | Attendance | `media_1797771381898_37bf227e.jpg` | `features/parent/presentation/parent_tuition_ops_screens.dart` | `/parent/attendance` | **NOT MATCH** | Honest unavailable scaffold only (no `attendance` table in V1.6.3; zero fake `85%`). |
| 26 | Schedule | `media_1797771381943_c9287ea5.jpg` | `features/parent/presentation/parent_tuition_ops_screens.dart` | `/parent/schedule` | **NOT MATCH** | Honest C-02 pending scaffold only (no calendar/timetable tables). |
| 27 | Payments & Fee History | `media_1797771382139_dcc19382.jpg` | `features/parent/presentation/parent_tuition_ops_screens.dart` | `/parent/fee-history` | **NOT MATCH** | Honest FREE-registration & empty ledger scaffold only (no recurring fee/invoice tables). |
| 28 | Learning Progress | `media_1797771382303_c4c30b4f.jpg` | `features/parent/presentation/parent_tuition_ops_screens.dart` | `/parent/learning-progress` | **NOT MATCH** | Honest unavailable scaffold only (no assessments/progress tables; zero fake `78%`). |
| 29 | Notifications | `media_1797771382340_fab1b545.jpg` | `features/parent/presentation/parent_notifications_screen.dart` | `/parent/notifications` | **NOT MATCH** | Preserves Phase 3E functional feed; lacks Ref 29 category pills & tinted cards. |
| 30 | My Profile | `media_1797771382436_1ee8ab24.jpg` | `features/parent/presentation/parent_profile_screen.dart` | `/parent/profile` | **NOT MATCH** | Uses older Phase 3B `AppHeroBanner` + `AppCard` list; lacks Ref 30 quick-tab bar & inline Children strip. |
| 31 | My Children | `media_1797771382463_c51a0a8e.jpg` | `features/parent/presentation/parent_children_screen.dart` | `/parent/children` | **NOT MATCH** | Honest schema-pending empty state (no `children` table in V1.6.3). |
| 32 | Add Child | `media_1797771382492_53b66e8c.jpg` | `features/parent/presentation/parent_add_child_screen.dart` | `/parent/children/add` | **PARTIAL** | Clean 3-step wizard indicator & form fields; `Save Child` disabled pending `children` schema. |

### Phase 3J — Parent Settings, Support & Reviews (Refs 33–40)
| Ref | Screen Name | Reference Image | Flutter File | Route | Status | Findings |
|----:|-------------|-----------------|--------------|-------|--------|----------|
| 33 | Edit Child | `media_1797772659881_97d42d98.jpg` | `features/parent/presentation/parent_edit_child_screen.dart` | `/parent/children/edit` | **NOT MATCH** | Honest schema-pending empty state (`Update Changes` disabled). |
| 34 | Settings | `media_1797772659998_e4c86f13.jpg` | `features/settings/presentation/app_settings_screen.dart` | `/parent/settings` | **NOT MATCH** | Uses older Phase 3E `AppHeroBanner` + `ChoiceChip` appearance card; lacks Ref 34 grouped toggles/rows. |
| 35 | Help & Support | `media_1797772660550_7ef73e3a.jpg` | `features/parent/presentation/parent_help_support_screen.dart` | `/parent/help-support` | **PARTIAL** | Accurate FAQ accordion + Tickets/Messages CTAs; omits unconfigured hero photo, phone, email, and hours cards. |
| 36 | Raise Support Ticket | `media_1797772660299_363a0c45.jpg` | `features/communication/presentation/support_tickets_screen.dart` | `/parent/support` | **NOT MATCH** | Preserves Phase 3E functional form; lacks Ref 36 visual layout & attachments (deferred). |
| 37 | Support Ticket Details | `media_1797772660897_47561e4a.jpg` | `features/communication/presentation/support_ticket_detail_screen.dart` | `/parent/support/:ticketId` | **NOT MATCH** | Preserves Phase 3E functional detail view; lacks Ref 37 progress stepper & reply timeline UI. |
| 38 | Reviews & Ratings | `media_1797772660828_fe7e22cb.jpg` | `features/communication/presentation/reviews_screen.dart` | `/parent/reviews` | **NOT MATCH** | Preserves Phase 3E functional 3-tab screen; lacks Ref 38 multi-aspect star cards. |
| 39 | My Reviews | `media_1797772660986_dc4abd07.jpg` | `features/communication/presentation/reviews_screen.dart` | `/parent/reviews` | **NOT MATCH** | Uses Phase 3E `My Submissions` tab; lacks Ref 39 summary strip & Edit/Delete cards. |
| 40 | All Tutor Reviews | `media_1797772660986_f2899189.jpg` | `features/communication/presentation/reviews_screen.dart` | `/parent/reviews` | **NOT MATCH** | Uses Phase 3E `Published` tab; lacks Ref 40 public review stats & search/filter bar. |

---

## 4. Screens That Still Need Visual Redesign (When Approved)

1. **Can be visually upgraded immediately (backend already exists):**
   - Ref 19 `Requirement Details`, Ref 22 `Messages & Chat`, Ref 29 `Notifications`, Ref 30 `My Profile`, Ref 34 `Settings`, Ref 36 `Raise Support Ticket`, Ref 37 `Support Ticket Details`, Refs 38–40 `Reviews` (3 tabs).
2. **Blocked on future approved schema/business rules (keep honest fail-closed UI until approved):**
   - Ref 24 `Active Tuition` ops cards, Ref 25 `Attendance`, Ref 26 `Schedule`, Ref 27 `Fee History`, Ref 28 `Learning Progress`, Ref 31 `My Children`, Ref 33 `Edit Child`.

---

## 5. Audit Integrity Confirmation

- Source code modified: **None**.
- Database / RLS / Edge Functions modified: **None**.
- Git commit / push performed: **None**.
