from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from uuid import UUID
from datetime import datetime
from decimal import Decimal
from collections import defaultdict

from app.database import get_db
from app.models.settlement import Settlement
from app.models.group import Group, GroupMember
from app.models.user import User
from app.models.expense import Expense
from app.utils.token import get_current_user
from app.schemas.settlement import SettlementCreate
from pydantic import BaseModel

router = APIRouter(
    prefix="/settlements",
    tags=["Settlements"]
)

# 🧩 Helper function: compute balances dynamically
def _compute_balances(db: Session, group_id: UUID):
    paid = defaultdict(Decimal)
    owed = defaultdict(Decimal)

    expenses = db.query(Expense).filter(Expense.group_id == group_id).all()
    if not expenses:
        return {}

    expense_ids = [e.id for e in expenses]
    participants = (
        db.query(ExpenseParticipant)
        .filter(ExpenseParticipant.expense_id.in_(expense_ids))
        .all()
    )

    # Calculate paid and owed amounts
    for exp in expenses:
        paid[exp.paid_by] += Decimal(exp.amount or 0)

    for p in participants:
        owed[p.user_id] += Decimal(p.share_amount or 0)

    balances = {}
    for user_id in set(list(paid.keys()) + list(owed.keys())):
        balances[user_id] = paid[user_id] - owed[user_id]

    return balances


# ✅ Create a new settlement (partial or full)
@router.post("/")
def create_settlement(
    data: SettlementCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    if data.amount <= 0:
        raise HTTPException(status_code=400, detail="Settlement amount must be positive")

    group = db.query(Group).filter(Group.id == data.group_id).first()
    if not group:
        raise HTTPException(status_code=404, detail="Group not found")

    # ✅ Ensure both users belong to the group
    from_member = (
        db.query(GroupMember)
        .filter(GroupMember.group_id == data.group_id, GroupMember.user_id == data.from_user_id)
        .first()
    )
    to_member = (
        db.query(GroupMember)
        .filter(GroupMember.group_id == data.group_id, GroupMember.user_id == data.to_user_id)
        .first()
    )
    if not from_member or not to_member:
        raise HTTPException(status_code=403, detail="Both users must be members of the group")

    # ✅ Check duplicate
    recent = (
        db.query(Settlement)
        .filter(
            Settlement.group_id == data.group_id,
            Settlement.from_user_id == data.from_user_id,
            Settlement.to_user_id == data.to_user_id,
            Settlement.amount == data.amount,
        )
        .first()
    )
    if recent:
        raise HTTPException(status_code=400, detail="Similar settlement already recorded")

    settlement = Settlement(
        group_id=data.group_id,
        from_user_id=data.from_user_id,
        to_user_id=data.to_user_id,
        amount=data.amount,
        currency=data.currency,
        created_by=current_user.id,
        is_applied=False
    )

    db.add(settlement)
    db.commit()
    db.refresh(settlement)

    return {
        "message": "Settlement recorded successfully",
        "settlement": {
            "id": str(settlement.id),
            "group_id": str(data.group_id),
            "from_user_id": str(data.from_user_id),
            "to_user_id": str(data.to_user_id),
            "amount": float(data.amount),
            "currency": data.currency,
            "is_applied": settlement.is_applied,
            "created_at": settlement.created_at
        }
    }


def _apply_partial_settlement(balances, from_user_id: UUID, to_user_id: UUID, amount: Decimal):
    """
    Adjust balances for a partial settlement:
    - Debtor (from_user) owes less
    - Creditor (to_user) gets less owed
    """
    if from_user_id not in balances:
        balances[from_user_id] = Decimal(0)
    if to_user_id not in balances:
        balances[to_user_id] = Decimal(0)

    balances[from_user_id] += amount
    balances[to_user_id] -= amount


# ✅ Get all settlements for a group
@router.get("/group/{group_id}")
def get_group_settlements(
    group_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    # Ensure user belongs to this group
    member = (
        db.query(GroupMember)
        .filter(GroupMember.group_id == group_id, GroupMember.user_id == current_user.id)
        .first()
    )
    if not member:
        raise HTTPException(status_code=403, detail="Access denied: not a group member")

    settlements = (
        db.query(Settlement)
        .filter(Settlement.group_id == group_id)
        .order_by(Settlement.created_at.desc())
        .all()
    )

    if not settlements:
        return {"message": "No settlements found for this group"}

    results = []
    for s in settlements:
        from_user = db.query(User).filter(User.id == s.from_user_id).first()
        to_user = db.query(User).filter(User.id == s.to_user_id).first()
        results.append({
            "id": str(s.id),
            "from_user": from_user.name if from_user else "Unknown",
            "to_user": to_user.name if to_user else "Unknown",
            "amount": float(s.amount),
            "currency": s.currency,
            "is_applied": s.is_applied,
            "created_at": s.created_at,
        })

    return {"group_id": str(group_id), "settlements": results}


# ✅ Delete a settlement (only admin or creator)
@router.delete("/{settlement_id}")
def delete_settlement(
    settlement_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    settlement = db.query(Settlement).filter(Settlement.id == settlement_id).first()
    if not settlement:
        raise HTTPException(status_code=404, detail="Settlement not found")

    group = db.query(Group).filter(Group.id == settlement.group_id).first()
    if not group:
        raise HTTPException(status_code=404, detail="Group not found")

    admin = (
        db.query(GroupMember)
        .filter(
            GroupMember.group_id == group.id,
            GroupMember.user_id == current_user.id,
            GroupMember.role == "admin",
        )
        .first()
    )

    if settlement.created_by != current_user.id and not admin:
        raise HTTPException(status_code=403, detail="Only creator or admin can delete this settlement")

    db.delete(settlement)
    db.commit()

    return {"message": "Settlement deleted successfully"}


# ✅ Get all settlements for the current user across groups
@router.get("/user")
def get_user_settlements(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    settlements = (
        db.query(Settlement)
        .filter(
            (Settlement.from_user_id == current_user.id)
            | (Settlement.to_user_id == current_user.id)
        )
        .order_by(Settlement.created_at.desc())
        .all()
    )

    results = []
    for s in settlements:
        from_user = db.query(User).filter(User.id == s.from_user_id).first()
        to_user = db.query(User).filter(User.id == s.to_user_id).first()
        group = db.query(Group).filter(Group.id == s.group_id).first()
        results.append({
            "id": str(s.id),
            "group_name": group.name if group else "Unknown",
            "from_user": from_user.name if from_user else "Unknown",
            "to_user": to_user.name if to_user else "Unknown",
            "amount": float(s.amount),
            "currency": s.currency,
            "is_applied": s.is_applied,
            "created_at": s.created_at,
        })

    return results
