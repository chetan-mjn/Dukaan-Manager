from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.database.dependencies import get_db
from app.models import User
from app.schemas.transactions import (
    PurchaseCreate,
    PurchaseLineInput,
    PurchaseLineUpdate,
    PurchasePageResponse,
    PurchaseResponse,
    PurchaseUpdate,
    TransactionCancellation
)
from app.services.purchases import (
    PurchaseCancelledError,
    PurchaseLineNotFoundError,
    PurchaseNotFoundError,
    PurchaseSupplierNotFoundError,
    add_purchase_line,
    cancel_purchase,
    create_purchase,
    delete_purchase_line,
    get_purchase,
    list_purchases,
    update_purchase,
    update_purchase_line
)
from app.services.transaction_common import (
    InsufficientStockError,
    ProductNotFoundError,
    TransactionHasPaymentsError
)
router = APIRouter(prefix="/api/v1/purchases", tags=["purchases"])


def _not_found() -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_404_NOT_FOUND,
        detail="Purchase, line, or product not found"
    )


@router.post(
    "",
    response_model=PurchaseResponse,
    status_code=status.HTTP_201_CREATED
)
def create_purchase_endpoint(
    payload: PurchaseCreate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return create_purchase(
            db,
            shop_id=current_user.shop_id,
            supplier=payload.supplier,
            purchase_date=payload.purchase_date,
            lines=[line.model_dump() for line in payload.lines],
            supplier_id=payload.supplier_id,
            amount_paid=payload.amount_paid,
            payment_mode=payload.payment_mode,
            actor_user_id=current_user.id
        )
    except ProductNotFoundError:
        raise _not_found() from None
    except PurchaseCancelledError:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Cancelled purchases cannot be changed"
        ) from None
    except PurchaseSupplierNotFoundError:
        raise HTTPException(status_code=404, detail="Supplier not found") from None
    except TransactionHasPaymentsError:
        raise HTTPException(
            status_code=409,
            detail="Payment cannot exceed the purchase total"
        ) from None


@router.get("", response_model=PurchasePageResponse)
def list_purchases_endpoint(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
    offset: Annotated[int, Query(ge=0)] = 0,
    limit: Annotated[int, Query(ge=1, le=100)] = 50
):
    items, total = list_purchases(
        db,
        shop_id=current_user.shop_id,
        offset=offset,
        limit=limit
    )
    return PurchasePageResponse(
        items=items,
        total=total,
        offset=offset,
        limit=limit
    )


@router.get("/{purchase_id}", response_model=PurchaseResponse)
def get_purchase_endpoint(
    purchase_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return get_purchase(
            db,
            shop_id=current_user.shop_id,
            purchase_id=purchase_id
        )
    except PurchaseNotFoundError:
        raise _not_found() from None


@router.patch("/{purchase_id}", response_model=PurchaseResponse)
def update_purchase_endpoint(
    purchase_id: int,
    payload: PurchaseUpdate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return update_purchase(
            db,
            shop_id=current_user.shop_id,
            purchase_id=purchase_id,
            values=payload.model_dump(exclude_unset=True),
            actor_user_id=current_user.id
        )
    except PurchaseNotFoundError:
        raise _not_found() from None
    except PurchaseCancelledError:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Cancelled purchases cannot be edited"
        ) from None
    except PurchaseSupplierNotFoundError:
        raise HTTPException(status_code=404, detail="Supplier not found") from None
    except TransactionHasPaymentsError:
        raise HTTPException(
            status_code=409,
            detail="Purchase changes cannot exceed recorded payments"
        ) from None
    except InsufficientStockError:
        raise HTTPException(
            status_code=409,
            detail="Purchase changes cannot result in negative stock"
        ) from None


@router.post("/{purchase_id}/cancel", response_model=PurchaseResponse)
def cancel_purchase_endpoint(
    purchase_id: int,
    payload: TransactionCancellation,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return cancel_purchase(
            db,
            shop_id=current_user.shop_id,
            purchase_id=purchase_id,
            cancelled_by_user_id=current_user.id,
            reason=payload.reason
        )
    except PurchaseNotFoundError:
        raise _not_found() from None
    except PurchaseCancelledError:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Purchase is already cancelled"
        ) from None
    except TransactionHasPaymentsError:
        raise HTTPException(
            status_code=409,
            detail="A purchase with payments cannot be cancelled"
        ) from None
    except InsufficientStockError:
        raise HTTPException(
            status_code=409,
            detail="Purchase cannot be cancelled while its stock is sold"
        ) from None


@router.post(
    "/{purchase_id}/lines",
    response_model=PurchaseResponse,
    status_code=status.HTTP_201_CREATED
)
def add_purchase_line_endpoint(
    purchase_id: int,
    payload: PurchaseLineInput,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return add_purchase_line(
            db,
            shop_id=current_user.shop_id,
            purchase_id=purchase_id,
            values=payload.model_dump(),
            actor_user_id=current_user.id
        )
    except PurchaseNotFoundError:
        raise _not_found() from None
    except ProductNotFoundError:
        raise _not_found() from None
    except PurchaseCancelledError:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Cancelled purchases cannot be changed"
        ) from None
    except TransactionHasPaymentsError:
        raise HTTPException(
            status_code=409,
            detail="Purchase change cannot exceed recorded payments"
        ) from None
    except InsufficientStockError:
        raise HTTPException(
            status_code=409,
            detail="Purchase change cannot result in negative stock"
        ) from None


@router.patch(
    "/{purchase_id}/lines/{line_id}",
    response_model=PurchaseResponse
)
def update_purchase_line_endpoint(
    purchase_id: int,
    line_id: int,
    payload: PurchaseLineUpdate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return update_purchase_line(
            db,
            shop_id=current_user.shop_id,
            purchase_id=purchase_id,
            line_id=line_id,
            values=payload.model_dump(exclude_unset=True),
            actor_user_id=current_user.id
        )
    except PurchaseNotFoundError:
        raise _not_found() from None
    except PurchaseLineNotFoundError:
        raise _not_found() from None
    except ProductNotFoundError:
        raise _not_found() from None
    except PurchaseCancelledError:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Cancelled purchases cannot be changed"
        ) from None
    except TransactionHasPaymentsError:
        raise HTTPException(
            status_code=409,
            detail="Purchase change cannot exceed recorded payments"
        ) from None
    except InsufficientStockError:
        raise HTTPException(
            status_code=409,
            detail="Purchase change cannot result in negative stock"
        ) from None


@router.delete(
    "/{purchase_id}/lines/{line_id}",
    response_model=PurchaseResponse
)
def delete_purchase_line_endpoint(
    purchase_id: int,
    line_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return delete_purchase_line(
            db,
            shop_id=current_user.shop_id,
            purchase_id=purchase_id,
            line_id=line_id,
            actor_user_id=current_user.id
        )
    except PurchaseNotFoundError:
        raise _not_found() from None
    except PurchaseLineNotFoundError:
        raise _not_found() from None
    except PurchaseCancelledError:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Cancelled purchases cannot be changed"
        ) from None
    except TransactionHasPaymentsError:
        raise HTTPException(
            status_code=409,
            detail="Purchase change cannot exceed recorded payments"
        ) from None
    except InsufficientStockError:
        raise HTTPException(
            status_code=409,
            detail="Purchase line change cannot result in negative stock"
        ) from None
