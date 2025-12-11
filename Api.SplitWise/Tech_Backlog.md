# 🧱 API.SplitWise — Technical Backlog

A living document to track progress, feature roadmap, and tech debt for the SplitWise-inspired backend (FastAPI + PostgreSQL).

---

## ✅ Completed Features (MVP Core)

| Module | Feature | Status | Notes |
|---------|----------|--------|-------|
| **Auth** | JWT-based login/register | ✅ Done | Token-based authentication with secure password hashing |
| **Users** | User CRUD APIs | ✅ Done | Supports basic user info and profile handling |
| **Groups** | Create group | ✅ Done | Logged-in user becomes admin |
| **Groups** | Get user’s groups (active/inactive) | ✅ Done | Filter groups by status |
| **Groups** | Add member by email | ✅ Done | If user not found → returns “User not found” |
| **Groups** | Get all members in a group | ✅ Done | Includes role (admin/member) |
| **Groups** | Update group details | ✅ Done | Admin-only |
| **Groups** | Remove member / delete group | ✅ Done | Role-based access control |
| **Expenses** | Add personal expense (`/expenses/personal`) | ✅ Done | Expense without group association |
| **Expenses** | Add group expense (`/expenses/group/{group_id}`) | ✅ Done | Equal, Percent, or Unequal split support |
| **Expenses** | Edit and delete expense | ✅ Done | Only payer can modify |
| **Expenses** | List personal and group expenses | ✅ Done | Sort by date or amount |
| **Balances** | Compute group-level balances | ✅ Done | Includes “who owes whom” summary |
| **Balances** | User overall balance summary | ✅ Done | “You owe others” or “You are owed” |
| **Settlements** | Manual payback tracking | ✅ Done | Records settlement transactions |

---

## 🚧 In Progress (Next Sprint)

| Module | Feature | Status | Notes |
|---------|----------|--------|-------|
| **Expenses** | Settlement record updates upon payment | 🏗️ In Progress | Auto-update balances after settlement |
| **Groups** | Notification on member add/remove | ⏸️ Planned | To be added post MVP, requires messaging integration |

---

## 📋 Backlog (Post-MVP Enhancements)

| Module | Feature | Priority | Notes |
|---------|----------|----------|-------|
| **Expenses** | Reporting & Analytics Filters | 🔜 Phase 2 | Filters: `from_date`, `to_date`, `min_amount`, `max_amount`, `split_type`, etc. |
| **Balances** | Group summary charts | 🔜 Phase 2 | Pie/Bar charts showing member-wise balances |
| **Expenses** | Expense category tagging | 🔜 Phase 2 | (e.g., Food, Travel, Rent) for insights dashboard |
| **Groups** | Archive/restore inactive groups | 🔜 Phase 2 | For better lifecycle management |
| **Notifications** | Email & Push notifications | 🔜 Phase 2 | On expense creation, member addition/removal |
| **Auth** | Forgot password / OTP verification | 🔜 Phase 2 | For production readiness |
| **Dashboard** | Monthly analytics & trend API | 🔜 Phase 2 | `/analytics/expenses-summary` & `/analytics/user-trends` |
| **Export** | Download reports in CSV/Excel | 🔜 Phase 3 | For admin/finance exports |
| **Performance** | Add Redis caching layer | 🔜 Phase 3 | Optimize frequent read queries |
| **Tech Debt** | Refactor balances for optimization | 🧾 Backlog | Consolidate group/user balance calculations for performance |

---

## 🧠 Future Ideas (Optional)
- 💰 **Smart settlement recommendations** — suggest minimal transactions to settle all debts.
- 🤖 **AI Insights** — auto-suggest spending habits or anomalies.
- 🌐 **Multi-currency support** — automatic FX conversion for cross-border groups.
- 🔒 **Audit trail & history** — full expense revision tracking.

---

### 📅 Last Updated
**Date:** 2025-10-18  
**Maintainer:** `Hema Chandra Gupta`  
**Project:** `API.SplitWise` (MVP Roadmap)
