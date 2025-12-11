from pydantic import BaseModel, EmailStr, Field, ConfigDict
from typing import Optional, List
from uuid import UUID
from datetime import datetime


# ✅ Base schema for group creation
class GroupCreate(BaseModel):
    name: str = Field(..., example="Weekend Trip")
    base_currency: str = Field(..., example="INR")


# ✅ Schema for group response
class GroupResponse(BaseModel):
    id: UUID
    name: str
    base_currency: str
    created_by: UUID
    is_active: bool
    created_at: datetime
    updated_at: Optional[datetime]

    model_config = ConfigDict(from_attributes=True)  # replaces orm_mode=True


# ✅ Schema for updating group details
class UpdateGroupRequest(BaseModel):
    name: Optional[str] = None
    base_currency: Optional[str] = None
    is_active: Optional[bool] = None


# ✅ Schema for group member response
class GroupMemberResponse(BaseModel):
    user_id: str
    name: str
    email: EmailStr
    role: str


# ✅ Schema for adding a new member
class AddMemberRequest(BaseModel):
    email: EmailStr = Field(..., example="newuser@example.com")
    role: Optional[str] = Field(default="member", example="member")

    model_config = ConfigDict(from_attributes=True)


# ✅ For internal debugging or listing
class GroupWithMembers(BaseModel):
    id: UUID
    name: str
    members: List[GroupMemberResponse]
