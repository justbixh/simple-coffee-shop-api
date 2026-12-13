"""Shapes of the data going in and out of the API. FastAPI rejects bad input with a 422."""
from datetime import datetime
from decimal import Decimal
from typing import Literal

from pydantic import BaseModel, Field

# Same three values as the ENUM in init.sql: bad data is stopped by the API and by the database.
Category = Literal["coffee", "tea", "pastry"]


class MenuItemIn(BaseModel):
    """What a client sends to create or update an item."""

    name: str = Field(min_length=1, max_length=100)
    category: Category
    # Decimal, never float, for money: in Python 0.1 + 0.2 == 0.30000000000000004.
    price: Decimal = Field(gt=0, max_digits=6, decimal_places=2)
    available: bool = True


class MenuItem(MenuItemIn):
    """What the API sends back."""

    id: int
    created_at: datetime
