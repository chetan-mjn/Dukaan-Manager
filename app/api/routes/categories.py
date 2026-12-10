from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.database.dependencies import get_db
from app.models import User
from app.schemas.categories import (
    CategoryCreate,
    CategoryResponse,
    CategoryUpdate
)
from app.services.categories import (
    CategoryInUseError,
    CategoryNotFoundError,
    create_category,
    delete_category,
    get_category,
    list_categories,
    update_category
)

router = APIRouter(
    prefix="/api/v1/categories",
    tags=["categories"]
)


@router.post(
    "",
    response_model=CategoryResponse,
    status_code=status.HTTP_201_CREATED
)
def create_category_endpoint(
    payload: CategoryCreate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    return create_category(
        db,
        shop_id=current_user.shop_id,
        name=payload.name
    )


@router.get("", response_model=list[CategoryResponse])
def list_categories_endpoint(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
    offset: Annotated[int, Query(ge=0)] = 0,
    limit: Annotated[int, Query(ge=1, le=100)] = 50
):
    return list_categories(
        db,
        shop_id=current_user.shop_id,
        offset=offset,
        limit=limit
    )


@router.get("/{category_id}", response_model=CategoryResponse)
def get_category_endpoint(
    category_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return get_category(
            db,
            shop_id=current_user.shop_id,
            category_id=category_id
        )
    except CategoryNotFoundError:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Category not found"
        ) from None


@router.patch("/{category_id}", response_model=CategoryResponse)
def update_category_endpoint(
    category_id: int,
    payload: CategoryUpdate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        return update_category(
            db,
            shop_id=current_user.shop_id,
            category_id=category_id,
            name=payload.name
        )
    except CategoryNotFoundError:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Category not found"
        ) from None


@router.delete(
    "/{category_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    response_class=Response
)
def delete_category_endpoint(
    category_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)]
):
    try:
        delete_category(
            db,
            shop_id=current_user.shop_id,
            category_id=category_id
        )
    except CategoryNotFoundError:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Category not found"
        ) from None
    except CategoryInUseError:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Category is assigned to one or more products"
        ) from None
    return Response(status_code=status.HTTP_204_NO_CONTENT)
