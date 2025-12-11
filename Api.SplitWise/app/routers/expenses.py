from fastapi import APIRouter, Depends, HTTPException, Body, Query
from sqlalchemy.orm import Session
from uuid import UUID
from datetime import datetime
from uuid import uuid4  # ✅ add this import at top

from app.database import get_db
from app.models.expense import Expense, ExpenseParticipant, ExternalMember
from app.models.group import Group, GroupMember
from app.models.user import User
from app.schemas.expense import ExpenseCreate, ExpenseResponse
from app.utils.token import get_current_user

router = APIRouter(
    prefix="/expenses",
    tags=["Expenses"]
)

# -------------------------------------------------
# 🧾 PERSONAL EXPENSE (no group)
# -------------------------------------------------
@router.post("/personal", response_model=ExpenseResponse)
def create_personal_expense(
    req: ExpenseCreate = Body(...),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    expense = Expense(
        description=req.description,
        amount=req.amount,
        currency=req.currency,
        paid_by=current_user.id,
        split_type=req.split_type,
        group_id=None,
        created_at=datetime.utcnow(),
        updated_at=datetime.utcnow()
    )
    db.add(expense)
    db.commit()
    db.refresh(expense)

    _apply_splits(expense, req, db)
    db.commit()
    return expense


# -------------------------------------------------
# 💸 GROUP EXPENSE (requires group_id)
# -------------------------------------------------
@router.post("/group/{group_id}", response_model=ExpenseResponse)
def create_group_expense(
    group_id: UUID,
    payload: dict,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    description = payload.get("description")
    amount = payload.get("amount")
    currency = payload.get("currency", "INR")
    paid_by = payload.get("paid_by")
    split_type = payload.get("split_type", "equal")
    participants = payload.get("participants", [])
    print(group_id)
    if not all([group_id, description, amount, paid_by]):
        raise HTTPException(status_code=400, detail="Missing required fields")

    # ✅ Validate payer is part of the group
    payer_member = (
        db.query(GroupMember)
        .filter(GroupMember.group_id == group_id, GroupMember.user_id == paid_by)
        .first()
    )
    if not payer_member:
        raise HTTPException(status_code=400, detail="Payer not part of group")

    # ✅ Create expense
    expense = Expense(
        id=uuid4(),
        group_id=group_id,
        description=description,
        amount=amount,
        currency=currency,
        paid_by=paid_by,  # ✅ accept payer as per selection
        split_type=split_type,
        created_by=current_user.id,  # who added it
    )
    db.add(expense)
    db.commit()
    db.refresh(expense)

    # ✅ Add participants
    for p in participants:
        db.add(
            ExpenseParticipant(
                expense_id=expense.id,
                user_id=p["user_id"],
                share_amount=p.get("share_amount", 0),
                percent=p.get("percent", 0),
            )
        )

    db.commit()

    return expense

# -------------------------------------------------
# ✏️ UPDATE EXPENSE
# -------------------------------------------------
@router.put("/{expense_id}", response_model=ExpenseResponse)
def update_expense(
    expense_id: UUID,
    req: ExpenseCreate = Body(...),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    expense = db.query(Expense).filter(Expense.id == expense_id).first()
    if not expense:
        raise HTTPException(status_code=404, detail="Expense not found")

    if expense.paid_by != current_user.id:
        raise HTTPException(status_code=403, detail="Only the payer can update this expense")

    expense.description = req.description or expense.description
    expense.amount = req.amount or expense.amount
    expense.currency = req.currency or expense.currency
    expense.split_type = req.split_type or expense.split_type
    expense.updated_at = datetime.utcnow()

    db.query(ExpenseParticipant).filter(ExpenseParticipant.expense_id == expense_id).delete()
    db.query(ExternalMember).filter(ExternalMember.expense_id == expense_id).delete()
    db.commit()

    _apply_splits(expense, req, db)
    db.commit()
    db.refresh(expense)
    return expense


# -------------------------------------------------
# 🗑️ DELETE EXPENSE
# -------------------------------------------------
@router.delete("/{expense_id}")
def delete_expense(
    expense_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    expense = db.query(Expense).filter(Expense.id == expense_id).first()
    if not expense:
        raise HTTPException(status_code=404, detail="Expense not found")

    if expense.paid_by != current_user.id:
        raise HTTPException(status_code=403, detail="Only the payer can delete this expense")

    db.delete(expense)
    db.commit()
    return {"message": "Expense deleted successfully"}


# -------------------------------------------------
# 📋 GET EXPENSE DETAILS
# -------------------------------------------------
@router.get("/{expense_id}", response_model=ExpenseResponse)
def get_expense_details(
    expense_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    expense = db.query(Expense).filter(Expense.id == expense_id).first()
    if not expense:
        raise HTTPException(status_code=404, detail="Expense not found")

    if expense.group_id:
        is_member = (
            db.query(GroupMember)
            .filter(GroupMember.group_id == expense.group_id, GroupMember.user_id == current_user.id)
            .first()
        )
        if not is_member:
            raise HTTPException(status_code=403, detail="You are not part of this group")

    return expense


# -------------------------------------------------
# 📜 LIST GROUP EXPENSES
# -------------------------------------------------
@router.get("/group/{group_id}")
def list_group_expenses(group_id: UUID, db: Session = Depends(get_db)):
    # Join Expense with User for paid_by details
    expenses = (
        db.query(Expense, User)
        .join(User, User.id == Expense.paid_by, isouter=True)
        .filter(Expense.group_id == group_id)
        .order_by(Expense.created_at.desc())
        .all()
    )

    result = []
    for expense, user in expenses:
        result.append({
            "id": str(expense.id),
            "description": expense.description,
            "amount": float(expense.amount),
            "currency": expense.currency,
            "split_type": expense.split_type,
            "paid_by": {
                "id": str(user.id) if user else None,
                "name": user.name if user else "Unknown",
                "email": user.email if user else None
            },
            "created_at": expense.created_at.isoformat()
        })

    return result

# -------------------------------------------------
# 📜 LIST PERSONAL EXPENSES
# -------------------------------------------------
@router.get("/personal/list", response_model=list[ExpenseResponse])
def list_personal_expenses(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
    sort_by: str = Query("date", enum=["date", "amount"]),
    order: str = Query("desc", enum=["asc", "desc"])
):
    query = db.query(Expense).filter(
        Expense.group_id.is_(None),
        Expense.paid_by == current_user.id
    )
    if sort_by == "amount":
        query = query.order_by(Expense.amount.desc() if order == "desc" else Expense.amount.asc())
    else:
        query = query.order_by(Expense.created_at.desc() if order == "desc" else Expense.created_at.asc())

    return query.all()


# -------------------------------------------------
# ♻️ HELPER — APPLY SPLIT LOGIC
# -------------------------------------------------
def _apply_splits(expense: Expense, req: ExpenseCreate, db: Session):
    if req.split_type == "equal":
        all_members = req.participants + req.externals
        if not all_members:
            raise HTTPException(status_code=400, detail="No participants found")
        share = round(req.amount / len(all_members), 2)

        for p in req.participants:
            db.add(ExpenseParticipant(expense_id=expense.id, user_id=p.user_id, share_amount=share))
        for e in req.externals:
            db.add(ExternalMember(expense_id=expense.id, name=e.name, email=e.email, share_amount=share))

    elif req.split_type == "percent":
        total_percent = sum([(p.percent or 0) for p in req.participants] + [(e.percent or 0) for e in req.externals])
        if abs(total_percent - 100) > 0.01:
            raise HTTPException(status_code=400, detail="Total percent must equal 100%")

        for p in req.participants:
            share = round(req.amount * (p.percent / 100), 2)
            db.add(ExpenseParticipant(expense_id=expense.id, user_id=p.user_id, share_amount=share))
        for e in req.externals:
            share = round(req.amount * (e.percent / 100), 2)
            db.add(ExternalMember(expense_id=expense.id, name=e.name, email=e.email, share_amount=share))

    elif req.split_type == "unequal":
        total = sum([(p.share_amount or 0) for p in req.participants] + [(e.share_amount or 0) for e in req.externals])
        if abs(total - req.amount) > 0.01:
            raise HTTPException(status_code=400, detail="Sum of shares must equal total amount")

        for p in req.participants:
            db.add(ExpenseParticipant(expense_id=expense.id, user_id=p.user_id, share_amount=p.share_amount))
        for e in req.externals:
            db.add(ExternalMember(expense_id=expense.id, name=e.name, email=e.email, share_amount=e.share_amount))
