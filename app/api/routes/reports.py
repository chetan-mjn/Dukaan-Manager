from datetime import date
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.database.dependencies import get_db
from app.models import User
from app.services.reports import (
    get_outstanding_report,
    get_purchase_report,
    get_sales_report
)

router = APIRouter(prefix="/api/v1/reports", tags=["reports"])


def _validate_range(start_date: date, end_date: date) -> None:
    if end_date < start_date:
        raise HTTPException(
            status_code=422,
            detail="end_date must be on or after start_date"
        )
    if (end_date - start_date).days > 366:
        raise HTTPException(
            status_code=422,
            detail="Report date range cannot exceed 366 days"
        )


@router.get("/sales")
def sales_report_endpoint(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
    start_date: Annotated[date, Query()],
    end_date: Annotated[date, Query()]
):
    _validate_range(start_date, end_date)
    return get_sales_report(
        db,
        shop_id=current_user.shop_id,
        start_date=start_date,
        end_date=end_date
    )


@router.get("/purchases")
def purchase_report_endpoint(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
    start_date: Annotated[date, Query()],
    end_date: Annotated[date, Query()]
):
    _validate_range(start_date, end_date)
    return get_purchase_report(
        db,
        shop_id=current_user.shop_id,
        start_date=start_date,
        end_date=end_date
    )


@router.get("/outstanding")
def outstanding_report_endpoint(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    return get_outstanding_report(db, shop_id=current_user.shop_id)
