import re
from typing import Optional

from dal.product_dal import ProductDAL
from exceptions import ValidationError
from models.product import Product


class ProductService:

    _NAME_ALLOWED_CHARS_REGEX = re.compile(r"^[a-zA-Z0-9áéíóúÁÉÍÓÚñÑüÜ\s,]+$")

    def __init__(self, product_dal: ProductDAL):
        self._product_dal = product_dal

    def list_products(self) -> list[Product]:
        return self._product_dal.get_all()

    def get_product(self, product_id: int) -> Optional[Product]:
        if not isinstance(product_id, int) or product_id <= 0:
            raise ValidationError("El identificador del producto debe ser un número entero positivo.")
        return self._product_dal.get_by_id(product_id)

    def validate_product_data(self, name: any, price: any, stock: any) -> tuple[str, float, int]:
        # 1. Validación de Nombre
        if name is None or not isinstance(name, str):
            raise ValidationError("El nombre del producto es obligatorio y debe ser texto.")

        cleaned_name = name.strip()
        if not cleaned_name:
            raise ValidationError("El nombre del producto no puede estar en blanco ni contener únicamente espacios.")

        if len(cleaned_name) > 50:
            raise ValidationError(f"El nombre del producto no puede superar los 50 caracteres (actual: {len(cleaned_name)}).")

        if "." in cleaned_name:
            raise ValidationError("El nombre del producto no debe contener puntos.")

        if not self._NAME_ALLOWED_CHARS_REGEX.match(cleaned_name):
            raise ValidationError("El nombre solo puede contener letras, números, espacios y comas. No se permiten caracteres especiales.")

        if ",," in cleaned_name:
            raise ValidationError("El nombre no debe contener comas consecutivas.")

        if cleaned_name.startswith(",") or cleaned_name.endswith(","):
            raise ValidationError("El nombre no puede comenzar ni terminar con una coma.")

        if not re.search(r"[a-zA-Z0-9áéíóúÁÉÍÓÚñÑüÜ]", cleaned_name):
            raise ValidationError("El nombre debe contener al menos una letra o número válido.")

        # 2. Validación de Precio
        if price is None:
            raise ValidationError("El precio del producto es obligatorio.")

        raw_price_str = str(price).strip()
        if len(raw_price_str) > 20:
            raise ValidationError(f"El valor del precio no puede superar los 20 caracteres (actual: {len(raw_price_str)}).")

        try:
            parsed_price = float(price)
        except (ValueError, TypeError):
            raise ValidationError("El precio debe ser un número válido.")

        if parsed_price <= 0:
            raise ValidationError("El precio debe ser mayor a 0.")

        # 3. Validación de Stock
        if stock is None:
            raise ValidationError("El stock del producto es obligatorio.")

        raw_stock_str = str(stock).strip()
        if len(raw_stock_str) > 10:
            raise ValidationError(f"El stock no puede superar los 10 caracteres (actual: {len(raw_stock_str)}).")

        try:
            # Validar que si viene como string contenga solo dígitos
            if isinstance(stock, str) and not raw_stock_str.isdigit():
                raise ValueError()
            parsed_stock = int(stock)
        except (ValueError, TypeError):
            raise ValidationError("El stock debe ser un número entero no negativo.")

        if parsed_stock < 0:
            raise ValidationError("El stock no puede ser un número negativo.")

        return cleaned_name, parsed_price, parsed_stock

    def create_product(self, name: any, price: any, stock: any) -> None:
        validated_name, validated_price, validated_stock = self.validate_product_data(name, price, stock)
        self._product_dal.create(validated_name, validated_price, validated_stock)
