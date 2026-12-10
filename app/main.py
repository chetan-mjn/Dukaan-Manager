from fastapi import FastAPI
from sqlalchemy.exc import SQLAlchemyError

from app.api.exception_handlers import database_error_handler
from app.api.router import api_router

app = FastAPI(
    title="Dukaan Manager API",
    description="Backend API for Dukaan Manager",
    version="1.0.0"
)

app.add_exception_handler(SQLAlchemyError, database_error_handler)
app.include_router(api_router)