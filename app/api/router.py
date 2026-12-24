from fastapi import APIRouter

from app.api.routes.auth import router as auth_router
from app.api.routes.categories import router as categories_router
from app.api.routes.customers import router as customers_router
from app.api.routes.dashboard import router as dashboard_router
from app.api.routes.health import router as health_router
from app.api.routes.products import router as products_router
from app.api.routes.purchases import router as purchases_router
from app.api.routes.reports import router as reports_router
from app.api.routes.sales import router as sales_router
from app.api.routes.shops import router as shops_router
from app.api.routes.stock import router as stock_router
from app.api.routes.suppliers import router as suppliers_router

api_router = APIRouter()
api_router.include_router(health_router)
api_router.include_router(auth_router)
api_router.include_router(categories_router)
api_router.include_router(customers_router)
api_router.include_router(dashboard_router)
api_router.include_router(reports_router)
api_router.include_router(shops_router)
api_router.include_router(products_router)
api_router.include_router(purchases_router)
api_router.include_router(sales_router)
api_router.include_router(stock_router)
api_router.include_router(suppliers_router)
