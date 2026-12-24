from pydantic import (
    BaseModel,
    ConfigDict,
    EmailStr,
    Field,
    StringConstraints,
    field_validator,
    model_validator
)
from typing import Annotated

MobileNumber = Annotated[
    str,
    StringConstraints(strip_whitespace=True, min_length=7, max_length=30)
]


class LoginRequest(BaseModel):
    email: EmailStr | None = None
    mobile_number: MobileNumber | None = None
    password: str = Field(min_length=1, max_length=128)

    @model_validator(mode="after")
    def require_login_identifier(self):
        if (self.email is None) == (self.mobile_number is None):
            raise ValueError("Provide either email or mobile_number")
        return self


class RegisterRequest(BaseModel):
    name: str = Field(min_length=1, max_length=100)
    email: EmailStr | None = None
    mobile_number: MobileNumber | None = None
    password: str = Field(min_length=8, max_length=128)
    shop_name: str = Field(min_length=1, max_length=150)
    shop_address: str | None = Field(default=None, max_length=500)
    business_category: str | None = Field(default=None, max_length=100)

    @field_validator("name", "shop_name")
    @classmethod
    def strip_required_text(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("This field must not be blank")
        return value

    @field_validator("mobile_number")
    @classmethod
    def normalize_mobile_number(cls, value: str | None) -> str | None:
        if value is None:
            return None
        value = value.strip()
        if not value:
            return None
        return value

    @model_validator(mode="after")
    def require_login_identifier(self):
        if self.email is None and self.mobile_number is None:
            raise ValueError("Provide an email or mobile number")
        return self


class UserResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    email: EmailStr | None
    mobile_number: str | None
    shop_id: int
    role: str


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int
