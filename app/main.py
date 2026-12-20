
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy.exc import SQLAlchemyError

from app.api.exception_handlers import database_error_handler
from app.api.router import api_router

app = FastAPI(
    title="Dukaan Manager API",
    description="Backend API for Dukaan Manager",
    version="1.0.0"
)

# Allow the local Flutter web application to access the API.
app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=r"https?://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.add_exception_handler(SQLAlchemyError, database_error_handler)
app.include_router(api_router)
