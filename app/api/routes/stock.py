from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.database.dependencies import get_db
from app.models import Product, User
from app.schemas.business import (
    StockAdjustmentCreate,
    StockMovementPageResponse,
    StockMovementResponse
)
from app.schemas.transactions import StockPageResponse
from app.services.stock import (
    create_stock_adjustment,
    list_stock,
    list_stock_movements
)
from app.services.transaction_common import (
    InsufficientStockError,
    ProductNotFoundError
)

router = APIRouter(prefix="/api/v1/stock", tags=["stock"])


@router.get("", response_model=StockPageResponse)
def list_stock_endpoint(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
    offset: Annotated[int, Query(ge=0)] = 0,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
    search: Annotated[str | None, Query(max_length=100)] = None,
    category_id: Annotated[int | None, Query(ge=1)] = None,
    is_active: bool | None = None,
    low_stock_only: bool = False
):
    items, total = list_stock(
        db,
        shop_id=current_user.shop_id,
        offset=offset,
        limit=limit,
        search=search,
        category_id=category_id,
        is_active=is_active,
        low_stock_only=low_stock_only
    )
    return StockPageResponse(
        items=items,
        total=total,
        offset=offset,
        limit=limit
    )


@router.post(
    "/products/{product_id}/adjustments",
    response_model=StockMovementResponse,
    status_code=status.HTTP_201_CREATED
)
def create_stock_adjustment_endpoint(
    product_id: int,
    payload: StockAdjustmentCreate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        movement = create_stock_adjustment(
            db,
            shop_id=current_user.shop_id,
            product_id=product_id,
            quantity_delta=payload.quantity_delta,
            reason=payload.reason,
            actor_user_id=current_user.id
        )
    except ProductNotFoundError:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Product not found"
        ) from None
    except InsufficientStockError:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Stock adjustment cannot result in negative stock"
        ) from None
    return {
        "id": movement.id,
        "shop_id": movement.shop_id,
        "product_id": movement.product_id,
        "product_name": db.get(Product, movement.product_id).name,
        "quantity_delta": movement.quantity_delta,
        "movement_type": movement.movement_type,
        "reference_type": movement.reference_type,
        "reference_id": movement.reference_id,
        "reason": movement.reason,
        "created_by_user_id": movement.created_by_user_id,
        "created_at": movement.created_at
    }


@router.get(
    "/products/{product_id}/movements",
    response_model=StockMovementPageResponse
)
def list_stock_movements_endpoint(
    product_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
    offset: Annotated[int, Query(ge=0)] = 0,
    limit: Annotated[int, Query(ge=1, le=100)] = 50
):
    try:
        items, total = list_stock_movements(
            db,
            shop_id=current_user.shop_id,
            product_id=product_id,
            offset=offset,
            limit=limit
        )
    except ProductNotFoundError:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Product not found"
        ) from None
    return {
        "items": items,
        "total": total,
        "offset": offset,
        "limit": limit
    }
