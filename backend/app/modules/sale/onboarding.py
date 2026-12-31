from typing import Annotated

from fastapi import Depends, Header
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.utils.authorization import (
    AuthenticatedPrincipal,
    get_active_customer,
    get_active_sale,
)

Sale = Annotated[AuthenticatedPrincipal, Depends(get_active_sale)]
Customer = Annotated[AuthenticatedPrincipal, Depends(get_active_customer)]
Database = Annotated[Session, Depends(get_db)]
Key = Annotated[str, Header(alias="Idempotency-Key")]


# Nhận thông tin chủ nhà và địa chỉ công trình sau khi ký.
class Owner(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    fullName: str = Field(min_length=1, max_length=255)
    address: str = Field(min_length=1, max_length=4000)
    floorCount: int = Field(ge=1, le=100)


# Ràng buộc phản hồi với phiên bản địa chỉ khách đã xem.
class AddressDecision(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    revision: int = Field(ge=1)
    confirmed: bool
    note: str = Field(default="", max_length=1000)
