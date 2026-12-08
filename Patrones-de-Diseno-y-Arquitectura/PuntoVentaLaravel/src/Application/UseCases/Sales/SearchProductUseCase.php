<?php

declare(strict_types=1);

namespace Application\UseCases\Sales;

use Application\DTOs\ProductSearchResultDTO;
use Domain\Entities\Product;
use Domain\Repositories\ProductRepositoryInterface;

class SearchProductUseCase
{
    public function __construct(
        private readonly ProductRepositoryInterface $productRepository
    ) {}

    /**
     * @return ProductSearchResultDTO[]
     */
    public function execute(string $searchTerm, string $searchBy): array
    {
        if (trim($searchTerm) === '') {
            return [];
        }

        if ($searchBy === 'id') {
            $product = $this->productRepository->findById((int) $searchTerm);
            $products = $product ? [$product] : [];
        } else {
            $products = $this->productRepository->searchByName($searchTerm);
        }

        return array_map(
            fn (Product $product) => new ProductSearchResultDTO(
                id:        $product->getProductId(),
                name:      $product->getName(),
                unitPrice: $product->getPrice(),
                stock:     $product->getStock()
            ),
            $products
        );
    }
}
