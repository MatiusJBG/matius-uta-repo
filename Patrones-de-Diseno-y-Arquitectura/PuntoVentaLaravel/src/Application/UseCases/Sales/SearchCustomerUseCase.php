<?php

declare(strict_types=1);

namespace Application\UseCases\Sales;

use Application\DTOs\CustomerSearchResultDTO;
use Domain\Entities\Customer;
use Domain\Repositories\CustomerRepositoryInterface;

class SearchCustomerUseCase
{
    public function __construct(
        private readonly CustomerRepositoryInterface $customerRepository
    ) {}

    /**
     * @return CustomerSearchResultDTO[]
     */
    public function execute(string $searchTerm, string $searchBy): array
    {
        if (trim($searchTerm) === '') {
            return [];
        }

        if ($searchBy === 'document') {
            $customers = $this->customerRepository->searchByDocumentNumber($searchTerm);
        } else {
            $customers = $this->customerRepository->searchByName($searchTerm);
        }

        return array_map(
            fn (Customer $customer) => new CustomerSearchResultDTO(
                id:             $customer->getCustomerId(),
                documentNumber: $customer->getDocumentNumber(),
                fullName:       $customer->getFirstName() . ' ' . $customer->getLastName(),
                phone:          $customer->getPhone(),
                email:          $customer->getEmail(),
                address:        $customer->getAddress()
            ),
            $customers
        );
    }
}
