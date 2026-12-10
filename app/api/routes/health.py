from fastapi import APIRouter, Depends
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.database.dependencies import get_db

router = APIRouter(tags=["health"])


@router.get("/")
def root():
    return {"message": "Dukaan Manager API is running!"}


@router.get("/db-check")
def database_check(db: Session = Depends(get_db)):
    result = db.execute(text("SELECT 1")).scalar_one()
    return {"database": "connected", "test_query_result": result}
