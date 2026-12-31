from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Path, Query, Response, status
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.database.dependencies import get_db
from app.models import User
from app.schemas.products import (
    ProductCreate,
    ProductListResponse,
    ProductResponse,
    ProductUpdate
)
from app.services.products import (
    DuplicateBarcodeError,
    DuplicateProductCodeError,
    ProductCategoryNotFoundError,
    ProductNotFoundError,
    create_product,
    deactivate_product,
    get_product,
    get_product_by_barcode,
    list_products,
    update_product
)

router = APIRouter(prefix="/api/v1/products", tags=["products"])


def _not_found() -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_404_NOT_FOUND,
        detail="Product or category not found"
    )


def _duplicate_barcode() -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_409_CONFLICT,
        detail="A product with this barcode already exists in this shop"
    )


def _duplicate_product_code() -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_409_CONFLICT,
        detail="A product with this code already exists in this shop"
    )


@router.post(
    "",
    response_model=ProductResponse,
    status_code=status.HTTP_201_CREATED
)
def create_product_endpoint(
    payload: ProductCreate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return create_product(
            db,
            shop_id=current_user.shop_id,
            values=payload.model_dump()
        )
    except ProductCategoryNotFoundError:
        raise _not_found() from None
    except DuplicateBarcodeError:
        raise _duplicate_barcode() from None
    except DuplicateProductCodeError:
        raise _duplicate_product_code() from None


@router.get("", response_model=ProductListResponse)
def list_products_endpoint(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
    offset: Annotated[int, Query(ge=0)] = 0,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
    search: Annotated[str | None, Query(max_length=100)] = None,
    category_id: Annotated[int | None, Query(ge=1)] = None,
    is_active: bool = True
):
    products, total = list_products(
        db,
        shop_id=current_user.shop_id,
        offset=offset,
        limit=limit,
        search=search,
        category_id=category_id,
        is_active=is_active
    )
    return ProductListResponse(
        items=products,
        total=total,
        offset=offset,
        limit=limit
    )


@router.get("/barcode/{barcode}", response_model=ProductResponse)
def get_product_by_barcode_endpoint(
    barcode: Annotated[str, Path(min_length=1, max_length=100)],
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
    include_inactive: bool = False
):
    try:
        return get_product_by_barcode(
            db,
            shop_id=current_user.shop_id,
            barcode=barcode,
            include_inactive=include_inactive
        )
    except ProductNotFoundError:
        raise _not_found() from None


@router.get("/{product_id}", response_model=ProductResponse)
def get_product_endpoint(
    product_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return get_product(
            db,
            shop_id=current_user.shop_id,
            product_id=product_id
        )
    except ProductNotFoundError:
        raise _not_found() from None


@router.patch("/{product_id}", response_model=ProductResponse)
def update_product_endpoint(
    product_id: int,
    payload: ProductUpdate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return update_product(
            db,
            shop_id=current_user.shop_id,
            product_id=product_id,
            values=payload.model_dump(exclude_unset=True)
        )
    except ProductNotFoundError:
        raise _not_found() from None
    except ProductCategoryNotFoundError:
        raise _not_found() from None
    except DuplicateBarcodeError:
        raise _duplicate_barcode() from None
    except DuplicateProductCodeError:
        raise _duplicate_product_code() from None


@router.delete(
    "/{product_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    response_class=Response
)
def delete_product_endpoint(
    product_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        deactivate_product(
            db,
            shop_id=current_user.shop_id,
            product_id=product_id
        )
    except ProductNotFoundError:
        raise _not_found() from None
    return Response(status_code=status.HTTP_204_NO_CONTENT)
