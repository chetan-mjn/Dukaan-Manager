from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.database.dependencies import get_db
from app.models import User
from app.schemas.business import (
    SupplierCreate,
    SupplierPageResponse,
    SupplierPaymentCreate,
    SupplierPaymentResponse,
    SupplierResponse,
    SupplierUpdate
)
from app.services.accounts import (
    AccountHasBalanceError,
    AccountNotFoundError,
    DuplicateAccountContactError,
    PaymentAllocationError,
    PaymentExceedsBalanceError,
    create_supplier,
    create_supplier_payment,
    get_supplier,
    list_suppliers,
    supplier_ledger,
    update_supplier
)

router = APIRouter(prefix="/api/v1/suppliers", tags=["suppliers"])


def _not_found() -> HTTPException:
    return HTTPException(status_code=404, detail="Supplier not found")


@router.post("", response_model=SupplierResponse, status_code=201)
def create_supplier_endpoint(
    payload: SupplierCreate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return create_supplier(
            db,
            shop_id=current_user.shop_id,
            values=payload.model_dump()
        )
    except DuplicateAccountContactError:
        raise HTTPException(
            status_code=409,
            detail="A supplier with this mobile number already exists"
        ) from None


@router.get("", response_model=SupplierPageResponse)
def list_suppliers_endpoint(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
    offset: Annotated[int, Query(ge=0)] = 0,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
    search: Annotated[str | None, Query(max_length=100)] = None,
    is_active: bool | None = True
):
    items, total = list_suppliers(
        db,
        shop_id=current_user.shop_id,
        offset=offset,
        limit=limit,
        search=search,
        is_active=is_active
    )
    return SupplierPageResponse(
        items=items,
        total=total,
        offset=offset,
        limit=limit
    )


@router.get("/{supplier_id}", response_model=SupplierResponse)
def get_supplier_endpoint(
    supplier_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return get_supplier(
            db,
            shop_id=current_user.shop_id,
            supplier_id=supplier_id
        )
    except AccountNotFoundError:
        raise _not_found() from None


@router.patch("/{supplier_id}", response_model=SupplierResponse)
def update_supplier_endpoint(
    supplier_id: int,
    payload: SupplierUpdate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return update_supplier(
            db,
            shop_id=current_user.shop_id,
            supplier_id=supplier_id,
            values=payload.model_dump(exclude_unset=True)
        )
    except AccountNotFoundError:
        raise _not_found() from None
    except AccountHasBalanceError:
        raise HTTPException(
            status_code=409,
            detail="A supplier with an outstanding balance cannot be deactivated"
        ) from None
    except DuplicateAccountContactError:
        raise HTTPException(
            status_code=409,
            detail="A supplier with this mobile number already exists"
        ) from None


@router.get("/{supplier_id}/ledger", response_model=list[dict])
def get_supplier_ledger_endpoint(
    supplier_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return supplier_ledger(
            db,
            shop_id=current_user.shop_id,
            supplier_id=supplier_id
        )
    except AccountNotFoundError:
        raise _not_found() from None


@router.post(
    "/{supplier_id}/payments",
    response_model=SupplierPaymentResponse,
    status_code=status.HTTP_201_CREATED
)
def record_supplier_payment_endpoint(
    supplier_id: int,
    payload: SupplierPaymentCreate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return create_supplier_payment(
            db,
            shop_id=current_user.shop_id,
            supplier_id=supplier_id,
            actor_user_id=current_user.id,
            values=payload.model_dump()
        )
    except AccountNotFoundError:
        raise _not_found() from None
    except PaymentExceedsBalanceError:
        raise HTTPException(
            status_code=409,
            detail="Payment cannot exceed the supplier's outstanding balance"
        ) from None
    except PaymentAllocationError:
        raise HTTPException(
            status_code=409,
            detail="Payment does not match the selected purchase balance"
        ) from None
