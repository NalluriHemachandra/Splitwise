from pydantic import BaseModel
from uuid import UUID
from datetime import datetime

class SettlementCreate(BaseModel):
    group_id: UUID
    from_user_id: UUID
    to_user_id: UUID
    amount: float
    currency: str = "INR"
    note: str | None = None

class SettlementResponse(BaseModel):
    id: UUID
    group_id: UUID
    payer_id: UUID
    receiver_id: UUID
    amount: float
    note: str | None
    created_at: datetime

    class Config:
        from_attributes = True
