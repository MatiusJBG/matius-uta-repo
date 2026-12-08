<?php

declare(strict_types=1);

namespace Application\DTOs;

readonly class CustomerSearchResultDTO
{
    public function __construct(
        public int $id,
        public string $documentNumber,
        public string $fullName,
        public ?string $phone,
        public ?string $email,
        public ?string $address
    ) {}
}
