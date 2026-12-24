from typing import Annotated

from fastapi import (
    APIRouter,
    Depends,
    HTTPException,
    Query,
    Response,
    status
)
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.database.dependencies import get_db
from app.models import User
from app.schemas.transactions import (
    SaleCreate,
    SaleLineInput,
    SaleLineUpdate,
    SalePageResponse,
    SaleResponse,
    SaleUpdate,
    TransactionCancellation
)
from app.services.sales import (
    SaleCancelledError,
    CustomerNotFoundError,
    SaleLineNotFoundError,
    SaleAmountExceedsTotalError,
    SaleCustomerRequiredError,
    SaleNotFoundError,
    add_sale_line,
    cancel_sale,
    create_sale,
    delete_sale_line,
    get_sale,
    list_sales,
    update_sale,
    update_sale_line
)
from app.services.transaction_common import (
    InactiveProductError,
    InsufficientStockError,
    ProductNotFoundError,
    TransactionHasPaymentsError
)
from app.services.bills import render_sale_bill

router = APIRouter(prefix="/api/v1/sales", tags=["sales"])


def _not_found() -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_404_NOT_FOUND,
        detail="Sale, line, or product not found"
    )


@router.post(
    "",
    response_model=SaleResponse,
    status_code=status.HTTP_201_CREATED
)
def create_sale_endpoint(
    payload: SaleCreate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return create_sale(
            db,
            shop_id=current_user.shop_id,
            customer=payload.customer,
            sale_date=payload.sale_date,
            lines=[line.model_dump() for line in payload.lines],
            customer_id=payload.customer_id,
            due_date=payload.due_date,
            amount_received=payload.amount_received,
            payment_mode=payload.payment_mode,
            actor_user_id=current_user.id
        )
    except ProductNotFoundError:
        raise _not_found() from None
    except InactiveProductError:
        raise HTTPException(
            status_code=409,
            detail="Inactive products cannot be sold"
        ) from None
    except InsufficientStockError:
        raise HTTPException(
            status_code=409,
            detail="Sale quantity exceeds available stock"
        ) from None
    except CustomerNotFoundError:
        raise HTTPException(status_code=404, detail="Customer not found") from None
    except SaleAmountExceedsTotalError:
        raise HTTPException(
            status_code=422,
            detail="Amount received cannot exceed the sale total"
        ) from None
    except SaleCustomerRequiredError:
        raise HTTPException(
            status_code=422,
            detail="A customer is required for credit sales"
        ) from None


@router.get("", response_model=SalePageResponse)
def list_sales_endpoint(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
    offset: Annotated[int, Query(ge=0)] = 0,
    limit: Annotated[int, Query(ge=1, le=100)] = 50
):
    items, total = list_sales(
        db,
        shop_id=current_user.shop_id,
        offset=offset,
        limit=limit
    )
    return SalePageResponse(
        items=items,
        total=total,
        offset=offset,
        limit=limit
    )


@router.get("/{sale_id}", response_model=SaleResponse)
def get_sale_endpoint(
    sale_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return get_sale(
            db,
            shop_id=current_user.shop_id,
            sale_id=sale_id
        )
    except SaleNotFoundError:
        raise _not_found() from None


@router.get("/{sale_id}/bill.pdf")
def download_sale_bill_endpoint(
    sale_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        sale = get_sale(
            db,
            shop_id=current_user.shop_id,
            sale_id=sale_id
        )
    except SaleNotFoundError:
        raise _not_found() from None
    if sale.cancelled_at is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Cancelled sales do not have a payable bill"
        )
    filename = f"bill-{sale.bill_number}.pdf"
    return Response(
        content=render_sale_bill(sale, current_user.shop),
        media_type="application/pdf",
        headers={"Content-Disposition": f'attachment; filename="{filename}"'}
    )


@router.post("/{sale_id}/cancel", response_model=SaleResponse)
def cancel_sale_endpoint(
    sale_id: int,
    payload: TransactionCancellation,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return cancel_sale(
            db,
            shop_id=current_user.shop_id,
            sale_id=sale_id,
            cancelled_by_user_id=current_user.id,
            reason=payload.reason
        )
    except SaleNotFoundError:
        raise _not_found() from None
    except SaleCancelledError:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Sale is already cancelled"
        ) from None
    except TransactionHasPaymentsError:
        raise HTTPException(
            status_code=409,
            detail="A sale with payments cannot be cancelled"
        ) from None


@router.patch("/{sale_id}", response_model=SaleResponse)
def update_sale_endpoint(
    sale_id: int,
    payload: SaleUpdate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return update_sale(
            db,
            shop_id=current_user.shop_id,
            sale_id=sale_id,
            values=payload.model_dump(exclude_unset=True),
            actor_user_id=current_user.id
        )
    except SaleNotFoundError:
        raise _not_found() from None
    except SaleCancelledError:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Cancelled sales cannot be edited"
        ) from None
    except CustomerNotFoundError:
        raise HTTPException(status_code=404, detail="Customer not found") from None
    except TransactionHasPaymentsError:
        raise HTTPException(
            status_code=409,
            detail="Sale changes cannot exceed recorded payments"
        ) from None


@router.post(
    "/{sale_id}/lines",
    response_model=SaleResponse,
    status_code=status.HTTP_201_CREATED
)
def add_sale_line_endpoint(
    sale_id: int,
    payload: SaleLineInput,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return add_sale_line(
            db,
            shop_id=current_user.shop_id,
            sale_id=sale_id,
            values=payload.model_dump(),
            actor_user_id=current_user.id
        )
    except SaleNotFoundError:
        raise _not_found() from None
    except ProductNotFoundError:
        raise _not_found() from None
    except SaleCancelledError:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Cancelled sales cannot be changed"
        ) from None
    except InactiveProductError:
        raise HTTPException(
            status_code=409,
            detail="Inactive products cannot be sold"
        ) from None
    except (InsufficientStockError, TransactionHasPaymentsError):
        raise HTTPException(
            status_code=409,
            detail="Sale line conflicts with available stock or recorded payments"
        ) from None


@router.patch("/{sale_id}/lines/{line_id}", response_model=SaleResponse)
def update_sale_line_endpoint(
    sale_id: int,
    line_id: int,
    payload: SaleLineUpdate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return update_sale_line(
            db,
            shop_id=current_user.shop_id,
            sale_id=sale_id,
            line_id=line_id,
            values=payload.model_dump(exclude_unset=True),
            actor_user_id=current_user.id
        )
    except SaleNotFoundError:
        raise _not_found() from None
    except SaleLineNotFoundError:
        raise _not_found() from None
    except ProductNotFoundError:
        raise _not_found() from None
    except SaleCancelledError:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Cancelled sales cannot be changed"
        ) from None
    except InactiveProductError:
        raise HTTPException(
            status_code=409,
            detail="Inactive products cannot be sold"
        ) from None
    except InsufficientStockError:
        raise HTTPException(
            status_code=409,
            detail="Sale quantity exceeds available stock"
        ) from None
    except TransactionHasPaymentsError:
        raise HTTPException(
            status_code=409,
            detail="Sale changes cannot exceed recorded payments"
        ) from None


@router.delete("/{sale_id}/lines/{line_id}", response_model=SaleResponse)
def delete_sale_line_endpoint(
    sale_id: int,
    line_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return delete_sale_line(
            db,
            shop_id=current_user.shop_id,
            sale_id=sale_id,
            line_id=line_id,
            actor_user_id=current_user.id
        )
    except SaleNotFoundError:
        raise _not_found() from None
    except SaleLineNotFoundError:
        raise _not_found() from None
    except SaleCancelledError:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Cancelled sales cannot be changed"
        ) from None
    except TransactionHasPaymentsError:
        raise HTTPException(
            status_code=409,
            detail="Sale change cannot exceed recorded payments"
        ) from None
