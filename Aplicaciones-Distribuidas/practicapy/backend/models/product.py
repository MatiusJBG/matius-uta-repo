from dataclasses import dataclass
from typing import Optional


@dataclass
class Product:

    id: Optional[int] = None
    name: Optional[str] = None
    price: Optional[float] = None
    stock: Optional[int] = None

    def to_dict(self) -> dict:
        return {
            "id": int(self.id) if self.id is not None else None,
            "name": str(self.name) if self.name is not None else "",
            "price": float(self.price) if self.price is not None else 0.0,
            "stock": int(self.stock) if self.stock is not None else 0,
        }
