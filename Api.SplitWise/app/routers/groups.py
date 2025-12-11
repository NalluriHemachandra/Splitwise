from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.orm import Session
from typing import List, Optional
from uuid import UUID
from datetime import datetime 
from uuid import uuid4  # ✅ add this import at top

from app.database import get_db
from app.models.group import Group, GroupMember
from app.models.user import User
from app.schemas.group import (
    GroupCreate,
    GroupResponse,
    UpdateGroupRequest,
    GroupMemberResponse,
    AddMemberRequest
)
from app.utils.token import get_current_user

router = APIRouter(
    prefix="/groups",
    tags=["Groups"]
)

# ✅ Create a new group
@router.post("/")
def create_group(
    payload: dict,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    name = payload.get("name")
    base_currency = payload.get("base_currency", "INR")
    members = payload.get("members", [])

    if not name:
        raise HTTPException(status_code=400, detail="Group name is required")

    # ✅ Correctly generate UUID instead of using the UUID class
    group = Group(
        id=uuid4(),
        name=name,
        base_currency=base_currency,
        created_by=current_user.id,
    )
    db.add(group)
    db.commit()
    db.refresh(group)

    # ✅ Add creator as admin
    db.add(GroupMember(group_id=group.id, user_id=current_user.id, role="admin"))

    # ✅ Add members by email if they exist
    for member in members:
        email = member.get("email")
        if not email:
            continue

        existing_user = db.query(User).filter(User.email == email).first()
        if not existing_user:
            raise HTTPException(status_code=404, detail=f"User {email} not found")

        already_member = (
            db.query(GroupMember)
            .filter(
                GroupMember.group_id == group.id,
                GroupMember.user_id == existing_user.id,
            )
            .first()
        )
        if not already_member:
            db.add(
                GroupMember(
                    group_id=group.id, user_id=existing_user.id, role="member"
                )
            )

    db.commit()

    return {
        "message": "Group created successfully",
        "group": {
            "id": str(group.id),
            "name": group.name,
            "base_currency": group.base_currency,
        },
    }

# ✅ Get all groups (logged-in user, with active/inactive filters)
@router.get("/", response_model=List[GroupResponse])
def get_groups(
    status: Optional[str] = Query(None, regex="^(active|inactive)$"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    query = (
        db.query(Group)
        .join(GroupMember)
        .filter(GroupMember.user_id == current_user.id)
    )

    if status == "active":
        query = query.filter(Group.is_active.is_(True))
    elif status == "inactive":
        query = query.filter(Group.is_active.is_(False))

    groups = query.order_by(Group.created_at.desc()).all()
    return groups


# ✅ Get all members in a group
@router.get("/{group_id}/members", response_model=List[GroupMemberResponse])
def get_group_members(
    group_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    # Validate group access
    is_member = (
        db.query(GroupMember)
        .filter(
            GroupMember.group_id == group_id,
            GroupMember.user_id == current_user.id
        )
        .first()
    )
    if not is_member:
        raise HTTPException(status_code=403, detail="Access denied: not a group member")

    # Query members with user details
    members = (
        db.query(GroupMember, User)
        .join(User, User.id == GroupMember.user_id)
        .filter(GroupMember.group_id == group_id)
        .all()
    )

    return [
        GroupMemberResponse(
            user_id=str(u.id),  # Convert UUID to string for JSON
            name=u.name,
            email=u.email,
            role=gm.role
        )
        for gm, u in members
    ]

# ✅ Add a new member to an existing group (by email)
@router.post("/{group_id}/members", response_model=GroupMemberResponse)
def add_group_member(
    group_id: UUID,
    req: AddMemberRequest,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    # ✅ Check if group exists
    group = db.query(Group).filter(Group.id == group_id).first()
    if not group:
        raise HTTPException(status_code=404, detail="Group not found")

    # ✅ Check if the current user is a member
    current_membership = (
        db.query(GroupMember)
        .filter(
            GroupMember.group_id == group_id,
            GroupMember.user_id == current_user.id
        )
        .first()
    )
    if not current_membership:
        raise HTTPException(status_code=403, detail="You are not a member of this group")

    # ✅ Find the user by email
    user_to_add = db.query(User).filter(User.email == req.email).first()
    if not user_to_add:
        raise HTTPException(status_code=404, detail=f"User with email '{req.email}' not found")

    # ✅ Check if already a member
    existing_member = (
        db.query(GroupMember)
        .filter(
            GroupMember.group_id == group_id,
            GroupMember.user_id == user_to_add.id
        )
        .first()
    )
    if existing_member:
        raise HTTPException(status_code=400, detail="User is already a member of this group")

    # ✅ Add user to group
    new_member = GroupMember(
        group_id=group_id,
        user_id=user_to_add.id,
        role=req.role or "member"
    )
    db.add(new_member)
    db.commit()
    db.refresh(new_member)

    return GroupMemberResponse(
        user_id=str(user_to_add.id),
        name=user_to_add.name,
        email=user_to_add.email,
        role=new_member.role
    )


# ✅ Update group details (admin only)
@router.put("/{group_id}", response_model=GroupResponse)
def update_group(
    group_id: UUID,
    req: UpdateGroupRequest,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    group = db.query(Group).filter(Group.id == group_id).first()
    if not group:
        raise HTTPException(status_code=404, detail="Group not found")

    # Check if current user is admin
    membership = (
        db.query(GroupMember)
        .filter(
            GroupMember.group_id == group_id,
            GroupMember.user_id == current_user.id
        )
        .first()
    )
    if not membership or membership.role != "admin":
        raise HTTPException(status_code=403, detail="Only admins can update the group")

    group.name = req.name or group.name
    group.base_currency = req.base_currency or group.base_currency
    group.is_active = req.is_active if req.is_active is not None else group.is_active
    group.updated_at = datetime.utcnow()

    db.commit()
    db.refresh(group)
    return group


# ✅ Remove a user from a group (admin only)
@router.delete("/{group_id}/members/{user_id}")
def remove_group_member(
    group_id: UUID,
    user_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    admin = (
        db.query(GroupMember)
        .filter(
            GroupMember.group_id == group_id,
            GroupMember.user_id == current_user.id,
            GroupMember.role == "admin"
        )
        .first()
    )
    if not admin:
        raise HTTPException(status_code=403, detail="Only admins can remove members")

    member = (
        db.query(GroupMember)
        .filter(
            GroupMember.group_id == group_id,
            GroupMember.user_id == user_id
        )
        .first()
    )
    if not member:
        raise HTTPException(status_code=404, detail="Member not found in group")

    db.delete(member)
    db.commit()
    return {"message": "Member removed successfully"}


# ✅ Delete a group (admin only)
@router.delete("/{group_id}")
def delete_group(
    group_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    group = db.query(Group).filter(Group.id == group_id).first()
    if not group:
        raise HTTPException(status_code=404, detail="Group not found")

    admin = (
        db.query(GroupMember)
        .filter(
            GroupMember.group_id == group_id,
            GroupMember.user_id == current_user.id,
            GroupMember.role == "admin"
        )
        .first()
    )
    if not admin:
        raise HTTPException(status_code=403, detail="Only admins can delete the group")

    db.delete(group)
    db.commit()
    return {"message": "Group deleted successfully"}

@router.get("/{group_id}/activity")
def get_group_activity(
    group_id: UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    # Verify access
    membership = (
        db.query(GroupMember)
        .filter(GroupMember.group_id == group_id, GroupMember.user_id == current_user.id)
        .first()
    )
    if not membership:
        raise HTTPException(status_code=403, detail="You are not part of this group")

    activities = []

    # 🧾 Expenses
    expenses = db.query(Expense).filter(Expense.group_id == group_id).all()
    for e in expenses:
        activities.append({
            "type": "expense",
            "message": f"{e.description} added for ₹{e.amount}",
            "created_at": e.created_at.strftime("%Y-%m-%d %H:%M:%S"),
        })

    # 💰 Settlements
    settlements = db.query(Settlement).filter(Settlement.group_id == group_id).all()
    for s in settlements:
        activities.append({
            "type": "settlement",
            "message": f"Settlement of ₹{s.amount} between users",
            "created_at": s.created_at.strftime("%Y-%m-%d %H:%M:%S"),
        })

    # 📥 Members
    members = db.query(GroupMember).filter(GroupMember.group_id == group_id).all()
    for m in members:
        activities.append({
            "type": "member_added",
            "message": f"Member joined: {m.user_id}",
            "created_at": m.created_at.strftime("%Y-%m-%d %H:%M:%S"),
        })

    # Sort chronologically (latest first)
    activities.sort(key=lambda x: x["created_at"], reverse=True)

    return activities
