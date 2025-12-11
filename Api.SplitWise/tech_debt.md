# 🧱 Tech Debt Backlog

This document tracks current technical debts, scalability improvements, and planned architectural enhancements for **API.SplitWise**.

---

## 🧩 1. Background Balance Recalculation & Caching System

### 📝 Description
Currently, group and user balances are computed on-demand every time `/balances/group/{group_id}` or `/balances/user` is requested.  
While this ensures accuracy, it can become inefficient for groups with hundreds of members or transactions.

Introduce a background recalculation & caching mechanism that:
- Detects changes when **expenses** or **settlements** are added, updated, or deleted.
- Recalculates balances asynchronously.
- Stores computed results in a new table `group_balances` for quick retrieval.

---

### ⚙️ Proposed Implementation
- Create table:
  ```sql
  CREATE TABLE group_balances (
      group_id UUID PRIMARY KEY REFERENCES groups(id) ON DELETE CASCADE,
      computed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
      balances JSONB NOT NULL
  );
