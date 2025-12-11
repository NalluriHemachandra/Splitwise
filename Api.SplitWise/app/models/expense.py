from sqlalchemy import Column, String, Numeric, ForeignKey, Boolean, DateTime, CheckConstraint
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
from datetime import datetime
import uuid

from app.database import Base

class Expense(Base):
    __tablename__ = "expenses"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    group_id = Column(UUID(as_uuid=True), ForeignKey("groups.id", ondelete="CASCADE"), nullable=True)
    description = Column(String, nullable=False)
    amount = Column(Numeric(12,2), nullable=False)
    currency = Column(String(10), default="INR")
    paid_by = Column(UUID(as_uuid=True), ForeignKey("users.id"))
    split_type = Column(String(20), nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    created_by = Column(UUID(as_uuid=True), ForeignKey("users.id"), nullable=False)

    participants = relationship("ExpenseParticipant", back_populates="expense")
    externals = relationship("ExternalMember", back_populates="expense")


class ExpenseParticipant(Base):
    __tablename__ = "expense_participants"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    expense_id = Column(UUID(as_uuid=True), ForeignKey("expenses.id", ondelete="CASCADE"))
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id"))
    share_amount = Column(Numeric(12,2))
    percent = Column(Numeric(5,2))
    is_settled = Column(Boolean, default=False)

    expense = relationship("Expense", back_populates="participants")


class ExternalMember(Base):
    __tablename__ = "external_members"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    expense_id = Column(UUID(as_uuid=True), ForeignKey("expenses.id", ondelete="CASCADE"))
    name = Column(String(100), nullable=False)
    email = Column(String(100))
    share_amount = Column(Numeric(12,2))
    percent = Column(Numeric(5,2))

    expense = relationship("Expense", back_populates="externals")
