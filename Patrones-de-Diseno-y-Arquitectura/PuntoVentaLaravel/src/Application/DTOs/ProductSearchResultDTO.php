<?php

declare(strict_types=1);

namespace Application\DTOs;

readonly class ProductSearchResultDTO
{
    public function __construct(
        public int $id,
        public string $name,
        public float $unitPrice,
        public int $stock
    ) {}
}
