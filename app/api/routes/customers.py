from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.database.dependencies import get_db
from app.models import User
from app.schemas.business import (
    CustomerCreate,
    CustomerPageResponse,
    CustomerResponse,
    CustomerUpdate,
    PaymentCreate,
    PaymentResponse
)
from app.services.accounts import (
    AccountHasBalanceError,
    AccountNotFoundError,
    DuplicateAccountContactError,
    PaymentAllocationError,
    PaymentExceedsBalanceError,
    create_customer,
    create_customer_payment,
    customer_ledger,
    get_customer,
    list_customers,
    update_customer
)

router = APIRouter(prefix="/api/v1/customers", tags=["customers"])


def _not_found() -> HTTPException:
    return HTTPException(status_code=404, detail="Customer not found")


@router.post("", response_model=CustomerResponse, status_code=201)
def create_customer_endpoint(
    payload: CustomerCreate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return create_customer(
            db,
            shop_id=current_user.shop_id,
            values=payload.model_dump()
        )
    except DuplicateAccountContactError:
        raise HTTPException(
            status_code=409,
            detail="A customer with this mobile number already exists"
        ) from None


@router.get("", response_model=CustomerPageResponse)
def list_customers_endpoint(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
    offset: Annotated[int, Query(ge=0)] = 0,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
    search: Annotated[str | None, Query(max_length=100)] = None,
    is_active: bool | None = True
):
    items, total = list_customers(
        db,
        shop_id=current_user.shop_id,
        offset=offset,
        limit=limit,
        search=search,
        is_active=is_active
    )
    return CustomerPageResponse(
        items=items,
        total=total,
        offset=offset,
        limit=limit
    )


@router.get("/{customer_id}", response_model=CustomerResponse)
def get_customer_endpoint(
    customer_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return get_customer(
            db,
            shop_id=current_user.shop_id,
            customer_id=customer_id
        )
    except AccountNotFoundError:
        raise _not_found() from None


@router.patch("/{customer_id}", response_model=CustomerResponse)
def update_customer_endpoint(
    customer_id: int,
    payload: CustomerUpdate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return update_customer(
            db,
            shop_id=current_user.shop_id,
            customer_id=customer_id,
            values=payload.model_dump(exclude_unset=True)
        )
    except AccountNotFoundError:
        raise _not_found() from None
    except AccountHasBalanceError:
        raise HTTPException(
            status_code=409,
            detail="A customer with an outstanding balance cannot be deactivated"
        ) from None
    except DuplicateAccountContactError:
        raise HTTPException(
            status_code=409,
            detail="A customer with this mobile number already exists"
        ) from None


@router.get("/{customer_id}/ledger", response_model=list[dict])
def get_customer_ledger_endpoint(
    customer_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return customer_ledger(
            db,
            shop_id=current_user.shop_id,
            customer_id=customer_id
        )
    except AccountNotFoundError:
        raise _not_found() from None


@router.post(
    "/{customer_id}/payments",
    response_model=PaymentResponse,
    status_code=status.HTTP_201_CREATED
)
def record_customer_payment_endpoint(
    customer_id: int,
    payload: PaymentCreate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return create_customer_payment(
            db,
            shop_id=current_user.shop_id,
            customer_id=customer_id,
            actor_user_id=current_user.id,
            values=payload.model_dump()
        )
    except AccountNotFoundError:
        raise _not_found() from None
    except PaymentExceedsBalanceError:
        raise HTTPException(
            status_code=409,
            detail="Payment cannot exceed the customer's outstanding balance"
        ) from None
    except PaymentAllocationError:
        raise HTTPException(
            status_code=409,
            detail="Payment does not match the selected customer's outstanding sale"
        ) from None
