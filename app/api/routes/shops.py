from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.database.dependencies import get_db
from app.database.transactions import commit_transaction
from app.models import Shop, User
from app.schemas.business import ShopProfileUpdate
from app.schemas.shops import ShopResponse

router = APIRouter(prefix="/api/v1/shops", tags=["shops"])


@router.get("/me", response_model=ShopResponse)
def get_my_shop(
    current_user: Annotated[User, Depends(get_current_user)]
):
    shop = current_user.shop
    return {
        "id": shop.id,
        "name": shop.name,
        "phone": shop.phone,
        "address": shop.address,
        "business_category": shop.business_category,
        "gstin": shop.gstin,
        "created_at": shop.created_at,
        "owner_name": current_user.name,
        "owner_email": current_user.email,
        "owner_mobile_number": current_user.mobile_number
    }


@router.patch("/me", response_model=ShopResponse)
def update_my_shop(
    payload: ShopProfileUpdate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    values = payload.model_dump(exclude_unset=True)
    owner_name = values.pop("owner_name", None)
    phone = values.get("phone")
    shop = db.scalar(
        select(Shop)
        .where(Shop.id == current_user.shop_id)
        .with_for_update()
    )
    if shop is None:
        raise HTTPException(status_code=404, detail="Shop not found")
    for field, value in values.items():
        setattr(shop, field, value)
    if owner_name is not None:
        current_user.name = owner_name
    if "phone" in values:
        current_user.mobile_number = phone
    try:
        commit_transaction(db)
    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="This mobile number is already registered"
        ) from None
    return {
        "id": shop.id,
        "name": shop.name,
        "phone": shop.phone,
        "address": shop.address,
        "business_category": shop.business_category,
        "gstin": shop.gstin,
        "created_at": shop.created_at,
        "owner_name": current_user.name,
        "owner_email": current_user.email,
        "owner_mobile_number": current_user.mobile_number
    }
