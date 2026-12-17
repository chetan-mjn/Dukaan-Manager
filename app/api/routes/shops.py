from typing import Annotated

from fastapi import APIRouter, Depends

from app.api.dependencies import get_current_user
from app.models import User
from app.schemas.shops import ShopResponse

router = APIRouter(prefix="/api/v1/shops", tags=["shops"])


@router.get("/me", response_model=ShopResponse)
def get_my_shop(
    current_user: Annotated[User, Depends(get_current_user)]
):
    return current_user.shop
