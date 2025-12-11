from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from uuid import UUID
from collections import defaultdict
from decimal import Decimal
from datetime import datetime
from sqlalchemy import String, cast

from app.database import get_db
from app.models.expense import Expense, ExpenseParticipant, ExternalMember
from app.models.group import GroupMember
from app.models.user import User
from app.models.settlement import Settlement
from app.utils.token import get_current_user

router = APIRouter(
    prefix="/balances",
    tags=["Balances"]
)


# ✅ Compute group-level balances (auto-applies settlements)
@router.get("/group/{group_id}")
def get_group_balance(
    group_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    # ✅ Ensure user is part of the group
    membership = (
        db.query(GroupMember)
        .filter(GroupMember.group_id == group_id, GroupMember.user_id == current_user.id)
        .first()
    )
    if not membership:
        raise HTTPException(status_code=403, detail="You are not part of this group")

    # ✅ Fetch all relevant records
    expenses = db.query(Expense).filter(Expense.group_id == group_id).all()
    settlements = db.query(Settlement).filter(Settlement.group_id == group_id).all()

    if not expenses and not settlements:
        return {
            "group_id": str(group_id),
            "balances": [],
            "message": "No expenses or settlements in this group"
        }

    paid = defaultdict(Decimal)
    owed = defaultdict(Decimal)

    # ✅ Process each expense
    for exp in expenses:
        print(f"Processing expense: {exp.description}, paid_by={exp.paid_by}, amount={exp.amount}")
        paid[exp.paid_by] += Decimal(exp.amount or 0)

        # Force UUID-safe match
        participants = db.query(ExpenseParticipant).filter(
            cast(ExpenseParticipant.expense_id, String) == str(exp.id)
        ).all()

        print(f"Found {len(participants)} participants for expense {exp.description}")
        for p in participants:
            owed[p.user_id] += Decimal(p.share_amount or 0)

        externals = db.query(ExternalMember).filter(
            cast(ExternalMember.expense_id, String) == str(exp.id)
        ).all()
        for e in externals:
            owed[e.name] += Decimal(e.share_amount or 0)

    # ✅ Apply settlements (from_user → to_user)
    applied_settlements = []
    for s in settlements:
        paid[s.from_user_id] += Decimal(s.amount)
        owed[s.to_user_id] += Decimal(s.amount)

        if not s.is_applied:
            s.is_applied = True
            s.applied_at = datetime.utcnow()
            applied_settlements.append(str(s.id))

    if applied_settlements:
        db.commit()

    # ✅ Compute final balances
    balances = {}
    for user_id in set(list(paid.keys()) + list(owed.keys())):
        balances[user_id] = paid[user_id] - owed[user_id]

    # ✅ Filter out externals
    filtered_balances = {uid: bal for uid, bal in balances.items() if isinstance(uid, UUID)}

    # ✅ Fetch all users
    user_map = {
        u.id: u
        for u in db.query(User).filter(User.id.in_(filtered_balances.keys())).all()
    }

    # ✅ Prepare readable output
    results = []
    for uid, net in filtered_balances.items():
        user = user_map.get(uid)
        if user:
            results.append({
                "user_id": str(user.id),
                "name": user.name,
                "email": user.email,
                "net_balance": float(round(net, 2))
            })

    # ✅ Compute settlements (who owes whom)
    debtors = [(u, n) for u, n in filtered_balances.items() if n < 0]
    creditors = [(u, n) for u, n in filtered_balances.items() if n > 0]

    settlements_list = []
    debtors.sort(key=lambda x: x[1])
    creditors.sort(key=lambda x: x[1], reverse=True)

    i, j = 0, 0
    while i < len(debtors) and j < len(creditors):
        debtor_id, debt_amt = debtors[i]
        creditor_id, credit_amt = creditors[j]

        settle_amt = min(-debt_amt, credit_amt)

        debtor_user = user_map.get(debtor_id)
        creditor_user = user_map.get(creditor_id)

        settlements_list.append({
            "from_user": debtor_user.name if debtor_user else str(debtor_id),
            "to_user": creditor_user.name if creditor_user else str(creditor_id),
            "amount": float(round(settle_amt, 2))
        })

        filtered_balances[debtor_id] += settle_amt
        filtered_balances[creditor_id] -= settle_amt

        if abs(filtered_balances[debtor_id]) < Decimal("0.005"):
            i += 1
        if abs(filtered_balances[creditor_id]) < Decimal("0.005"):
            j += 1

    return {
        "group_id": str(group_id),
        "balances": results,
        "settlements": settlements_list,
        "auto_applied_settlements": applied_settlements
    }

# ✅ Get overall user summary across groups (includes settlements)
@router.get("/user")
def get_user_balance_summary(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    expenses = db.query(Expense).filter(Expense.paid_by == current_user.id).all()
    participants = db.query(ExpenseParticipant).filter(ExpenseParticipant.user_id == current_user.id).all()
    settlements_made = db.query(Settlement).filter(Settlement.from_user_id == current_user.id).all()
    settlements_received = db.query(Settlement).filter(Settlement.to_user_id == current_user.id).all()

    total_paid = sum(float(exp.amount or 0) for exp in expenses)
    total_owed = sum(float(p.share_amount or 0) for p in participants)

    total_paid += sum(float(s.amount) for s in settlements_received)
    total_owed += sum(float(s.amount) for s in settlements_made)

    net = round(total_paid - total_owed, 2)

    return {
        "user_id": str(current_user.id),
        "name": current_user.name,
        "total_paid": round(total_paid, 2),
        "total_owed": round(total_owed, 2),
        "net_balance": net,
        "status": "You owe others" if net < 0 else "You are owed" if net > 0 else "Settled up"
    }
