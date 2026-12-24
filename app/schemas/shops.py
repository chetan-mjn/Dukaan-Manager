from datetime import datetime

from pydantic import BaseModel, ConfigDict, EmailStr


class ShopResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    phone: str | None = None
    address: str | None = None
    business_category: str | None = None
    gstin: str | None = None
    created_at: datetime
    owner_name: str | None = None
    owner_email: EmailStr | None = None
    owner_mobile_number: str | None = None
