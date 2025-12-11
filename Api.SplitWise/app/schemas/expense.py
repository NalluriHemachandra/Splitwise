from pydantic import BaseModel, EmailStr, Field
from typing import List, Optional
from uuid import UUID
from datetime import datetime

# ✅ Participant models
class ExpenseParticipantCreate(BaseModel):
    user_id: Optional[UUID]
    share_amount: Optional[float]
    percent: Optional[float]

class ExternalMemberCreate(BaseModel):
    name: str
    email: Optional[EmailStr]
    share_amount: Optional[float]
    percent: Optional[float]


# ✅ Expense creation
class ExpenseCreate(BaseModel):
    group_id: Optional[UUID]
    description: str
    amount: float
    currency: Optional[str] = "INR"
    paid_by: UUID
    split_type: str
    participants: List[ExpenseParticipantCreate]
    externals: Optional[List[ExternalMemberCreate]] = []


# ✅ Expense response
class ExpenseResponse(BaseModel):
    id: UUID
    description: str
    amount: float
    currency: str
    split_type: str
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True
