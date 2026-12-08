@extends('layouts.app')
@section('title', 'Punto de Venta')

@section('content')
<div class="flex flex-col sm:flex-row gap-6 bg-transparent" x-data="posSystem()">
    
    <!-- Left Column: Customer & Payment Info -->
    <div class="w-full sm:w-1/3 flex flex-col gap-6">
        
        <!-- Customer Panel -->
        <div class="bg-white rounded-2xl shadow-sm border border-slate-200 overflow-hidden flex-shrink-0">
            <div class="bg-slate-900 px-4 py-3 flex justify-between items-center">
                <h3 class="text-white font-medium flex items-center gap-2">
                    <i data-lucide="users" class="w-4 h-4 text-indigo-400"></i> Cliente
                </h3>
            </div>
            
            <div class="p-4">
                <!-- If No Customer Selected -->
                <div x-show="!selectedCustomer" x-transition class="flex flex-col gap-3">
                    <button type="button" @click="showCustomerModal = true; $nextTick(() => $refs.customerSearchInput.focus())" 
                            class="w-full flex items-center justify-center gap-2 rounded-xl bg-white px-4 py-8 border-2 border-dashed border-slate-300 text-sm font-semibold text-slate-600 hover:border-indigo-500 hover:text-indigo-600 transition-all group">
                        <div class="w-10 h-10 rounded-full bg-slate-100 group-hover:bg-indigo-50 flex items-center justify-center transition-colors">
                            <i data-lucide="search" class="w-5 h-5"></i>
                        </div>
                        <span class="text-base">Buscar Cliente en Directorio</span>
                    </button>
                </div>

                <!-- If Customer Selected -->
                <div x-show="selectedCustomer" x-transition class="bg-gradient-to-br from-indigo-50 to-white rounded-xl border border-indigo-100 p-4 relative">
                    <button type="button" @click="removeCustomer()" class="absolute top-3 right-3 text-slate-400 hover:text-red-500 transition-colors bg-white rounded-full p-1 shadow-sm border border-slate-100">
                        <i data-lucide="x" class="w-4 h-4"></i>
                    </button>
                    <div class="flex items-start gap-4">
                        <div class="w-12 h-12 rounded-full bg-indigo-100 flex items-center justify-center flex-shrink-0 border border-indigo-200">
                            <i data-lucide="user" class="w-6 h-6 text-indigo-600"></i>
                        </div>
                        <div class="flex-1">
                            <h4 class="font-semibold text-slate-900 text-base" x-text="selectedCustomer?.fullName"></h4>
                            <div class="mt-1 flex flex-col gap-1 text-xs text-slate-600">
                                <p class="flex items-center gap-1.5"><i data-lucide="id-card" class="w-3.5 h-3.5 text-slate-400"></i> <span x-text="selectedCustomer?.documentNumber"></span></p>
                                <p class="flex items-center gap-1.5" x-show="selectedCustomer?.phone"><i data-lucide="phone" class="w-3.5 h-3.5 text-slate-400"></i> <span x-text="selectedCustomer?.phone"></span></p>
                                <p class="flex items-center gap-1.5" x-show="selectedCustomer?.email"><i data-lucide="mail" class="w-3.5 h-3.5 text-slate-400"></i> <span x-text="selectedCustomer?.email"></span></p>
                            </div>
                        </div>
                    </div>
                    <button type="button" @click="showCustomerModal = true; $nextTick(() => $refs.customerSearchInput.focus())" class="mt-4 w-full py-2 text-xs font-medium text-indigo-600 bg-white border border-indigo-200 rounded-lg hover:bg-indigo-50 transition-colors">
                        Cambiar Cliente
                    </button>
                </div>
            </div>
        </div>

        <!-- Payment Method -->
        <div class="bg-white rounded-2xl shadow-sm border border-slate-200 flex-1 overflow-hidden flex flex-col">
             <div class="bg-slate-50 px-4 py-3 border-b border-slate-200">
                <h3 class="text-slate-700 font-medium flex items-center gap-2">
                    <i data-lucide="credit-card" class="w-4 h-4 text-indigo-500"></i> Cobro
                </h3>
            </div>
            <div class="p-4 flex-1 flex flex-col justify-between">
                <div>
                    <label class="block text-sm font-medium text-slate-700 mb-2">Método de Pago</label>
                    <select x-model="paymentMethodId" class="block w-full rounded-xl border-0 py-2.5 pl-3 pr-10 text-slate-900 ring-1 ring-inset ring-slate-300 focus:ring-2 focus:ring-indigo-600 sm:text-sm shadow-sm transition-all cursor-pointer">
                        <option value="">— Seleccione —</option>
                        @foreach($paymentMethods as $method)
                            <option value="{{ $method->PaymentMethodId }}">{{ $method->Name }}</option>
                        @endforeach
                    </select>
                </div>

                <div class="mt-6">
                    <div class="bg-slate-100 rounded-xl p-4 border border-slate-200">
                        <div class="flex justify-between items-center text-slate-500 mb-2">
                            <span class="text-sm">Subtotal</span>
                            <span class="font-mono text-sm">$ <span x-text="subtotal.toFixed(2)"></span></span>
                        </div>
                        <div class="flex justify-between items-center text-slate-500 mb-4">
                            <span class="text-sm">IVA (15%)</span>
                            <span class="font-mono text-sm">$ <span x-text="(subtotal * 0.15).toFixed(2)"></span></span>
                        </div>
                        <div class="flex justify-between items-center text-indigo-600 pt-3 border-t border-slate-200">
                            <span class="font-bold text-lg">Total</span>
                            <span class="font-mono font-bold text-2xl">$ <span x-text="(subtotal * 1.15).toFixed(2)"></span></span>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>

    <!-- Main Column: Products & Cart -->
    <div class="w-full sm:w-2/3 flex flex-col gap-6">
        
        <!-- Product Search Panel -->
        <div class="bg-white rounded-2xl shadow-sm border border-slate-200 overflow-hidden flex-shrink-0 z-10">
            <div class="p-4">
                <div class="flex flex-col sm:flex-row gap-4 items-center">
                    
                    <button type="button" @click="showProductModal = true; $nextTick(() => $refs.productSearchInput.focus())"
                            class="w-full flex items-center justify-center gap-2 rounded-xl bg-slate-900 px-6 py-3 text-sm font-semibold text-white shadow-sm hover:bg-slate-800 transition-all">
                        <i data-lucide="search" class="w-4 h-4"></i>
                        Buscar producto en Catálogo
                    </button>
                </div>
            </div>
        </div>

        <!-- Cart Table -->
        <div class="bg-white rounded-2xl shadow-sm border border-slate-200 flex-1 flex flex-col overflow-hidden relative min-h-[400px]">
            <div class="overflow-y-auto flex-1">
                <table class="min-w-full divide-y divide-slate-200">
                    <thead class="bg-slate-50 sticky top-0 z-10">
                        <tr>
                            <th scope="col" class="py-3.5 pl-6 pr-3 text-left text-xs font-semibold text-slate-500 uppercase tracking-wider">Producto</th>
                            <th scope="col" class="px-3 py-3.5 text-center text-xs font-semibold text-slate-500 uppercase tracking-wider w-32">Cant.</th>
                            <th scope="col" class="px-3 py-3.5 text-right text-xs font-semibold text-slate-500 uppercase tracking-wider w-32">Precio</th>
                            <th scope="col" class="px-3 py-3.5 text-right text-xs font-semibold text-slate-500 uppercase tracking-wider w-32">Total</th>
                            <th scope="col" class="relative py-3.5 pl-3 pr-6 w-16"></th>
                        </tr>
                    </thead>
                    <tbody class="divide-y divide-slate-100 bg-white">
                        <tr x-show="cart.length === 0">
                            <td colspan="5" class="py-16 text-center text-slate-400">
                                <i data-lucide="shopping-cart" class="w-12 h-12 mx-auto mb-3 opacity-20 text-slate-900"></i>
                                <p class="text-sm">El carrito está vacío</p>
                                <p class="text-xs mt-1">Busque y agregue productos para comenzar</p>
                            </td>
                        </tr>
                        <template x-for="item in cart" :key="item.productId">
                            <tr class="hover:bg-slate-50/50 transition-colors group">
                                <td class="py-3 pl-6 pr-3">
                                    <div class="font-medium text-slate-900 text-sm" x-text="item.name"></div>
                                    <div class="text-xs text-slate-500 mt-0.5">Stock max: <span x-text="item.stock"></span></div>
                                </td>
                                <td class="px-3 py-3">
                                    <input type="number" x-model.number="item.quantity" @change="updateQuantity(item)" min="1" :max="item.stock"
                                           class="block w-full rounded-lg border-0 py-1.5 px-2 text-slate-900 shadow-sm ring-1 ring-inset ring-slate-300 focus:ring-2 focus:ring-inset focus:ring-indigo-600 sm:text-sm text-center font-mono font-bold bg-white">
                                </td>
                                <td class="px-3 py-3 text-right font-mono text-sm text-slate-600">
                                    $<span x-text="item.unitPrice.toFixed(2)"></span>
                                </td>
                                <td class="px-3 py-3 text-right font-mono font-bold text-slate-900 text-sm">
                                    $<span x-text="(item.quantity * item.unitPrice).toFixed(2)"></span>
                                </td>
                                <td class="py-3 pl-3 pr-6 text-right">
                                    <button @click="removeFromCart(item.productId)" type="button" class="text-slate-300 hover:text-red-500 transition-colors p-1.5 rounded-md hover:bg-red-50">
                                        <i data-lucide="trash-2" class="w-4 h-4"></i>
                                    </button>
                                </td>
                            </tr>
                        </template>
                    </tbody>
                </table>
            </div>

            <!-- Checkout Action -->
            <div class="bg-white border-t border-slate-200 p-4">
                <form method="POST" action="{{ route('sales.store') }}" @submit.prevent="submitForm" id="saleForm">
                    @csrf
                    <input type="hidden" name="customerId" :value="selectedCustomer?.id">
                    <input type="hidden" name="paymentMethodId" :value="paymentMethodId">
                    <template x-for="(item, index) in cart" :key="index">
                        <div>
                            <input type="hidden" :name="`items[${index}][productId]`" :value="item.productId">
                            <input type="hidden" :name="`items[${index}][quantity]`" :value="item.quantity">
                            <input type="hidden" :name="`items[${index}][unitPrice]`" :value="item.unitPrice">
                        </div>
                    </template>

                    <button type="submit" 
                            :disabled="!isValid"
                            class="w-full flex items-center justify-center gap-2 rounded-xl bg-indigo-600 px-8 py-3.5 text-base font-bold text-white shadow-lg shadow-indigo-200 hover:bg-indigo-500 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-indigo-600 transition-all disabled:opacity-50 disabled:cursor-not-allowed">
                        <i data-lucide="check-circle" class="w-5 h-5"></i>
                        Procesar Venta
                    </button>
                </form>
            </div>
        </div>
    </div>

    <!-- Modal: Buscar Clientes -->
    <div x-show="showCustomerModal" class="relative z-50" aria-labelledby="modal-title" role="dialog" aria-modal="true" style="display: none;">
        <div x-show="showCustomerModal" x-transition.opacity class="fixed inset-0 bg-slate-900/60 backdrop-blur-sm transition-opacity"></div>
        <div class="fixed inset-0 z-10 w-screen overflow-y-auto">
            <div class="flex min-h-full items-end justify-center p-4 text-center sm:items-center sm:p-0">
                <div x-show="showCustomerModal" x-transition.scale.95 @click.away="showCustomerModal = false" class="relative transform overflow-hidden rounded-2xl bg-white text-left shadow-2xl transition-all sm:my-8 sm:w-full sm:max-w-4xl flex flex-col max-h-[78vh]">
                    
                    <!-- Header -->
                    <div class="bg-slate-50 px-5 py-3 border-b border-slate-200 flex items-center justify-between">
                        <h3 class="text-lg font-semibold leading-6 text-slate-900 flex items-center gap-2">
                            <i data-lucide="users" class="w-5 h-5 text-indigo-600"></i>
                            Directorio de Clientes
                        </h3>
                        <button type="button" @click="showCustomerModal = false" class="text-slate-400 hover:text-slate-500 transition-colors">
                            <i data-lucide="x" class="w-6 h-6"></i>
                        </button>
                    </div>

                    <!-- Search Inputs -->
                    <div class="px-5 py-3 border-b border-slate-100 bg-white">
                        <div class="grid gap-3 sm:grid-cols-2 sm:items-end">
                            <div class="flex flex-col gap-1">
                                <label class="text-[10px] font-semibold uppercase tracking-[0.2em] text-slate-500">Cédula</label>
                                <div class="relative">
                                    <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                                        <i data-lucide="id-card" class="h-4 w-4 text-slate-400"></i>
                                    </div>
                                    <input type="text" x-model="customerDocumentTerm" x-ref="customerSearchInput"
                                           @input.debounce.250ms="onCustomerDocumentInput()"
                                           placeholder="Ej. 1234567890"
                                           class="block w-full rounded-2xl border border-slate-200 py-2.5 pl-10 pr-3 text-sm text-slate-900 ring-1 ring-inset ring-slate-200 focus:ring-2 focus:ring-indigo-600 shadow-sm transition-all bg-slate-50 focus:bg-white">
                                </div>
                            </div>
                            <div class="flex flex-col gap-1">
                                <label class="text-[10px] font-semibold uppercase tracking-[0.2em] text-slate-500">Nombre / Apellido</label>
                                <div class="relative">
                                    <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                                        <i data-lucide="user" class="h-4 w-4 text-slate-400"></i>
                                    </div>
                                    <input type="text" x-model="customerNameTerm"
                                           @input.debounce.250ms="onCustomerNameInput()"
                                           placeholder="Ej. Pérez o María"
                                           class="block w-full rounded-2xl border border-slate-200 py-2.5 pl-10 pr-3 text-sm text-slate-900 ring-1 ring-inset ring-slate-200 focus:ring-2 focus:ring-indigo-600 shadow-sm transition-all bg-slate-50 focus:bg-white">
                                </div>
                            </div>
                        </div>
                    </div>

                    <!-- Table -->
                    <div class="overflow-x-auto overflow-y-auto flex-1 bg-white border border-slate-200 rounded-2xl shadow-sm p-2">
                        <table class="w-full table-auto border-collapse text-sm">
                            <thead class="bg-slate-50 sticky top-0 z-10 border-b border-slate-200">
                                <tr>
                                    <th scope="col" class="py-2 pl-4 pr-2 text-left text-[11px] font-semibold text-slate-500 uppercase tracking-[0.18em] border-r border-slate-200">Documento</th>
                                    <th scope="col" class="px-2 py-2 text-left text-[11px] font-semibold text-slate-500 uppercase tracking-[0.18em] border-r border-slate-200">Nombre completo</th>
                                    <th scope="col" class="px-2 py-2 text-left text-[11px] font-semibold text-slate-500 uppercase tracking-[0.18em] border-r border-slate-200">Teléfono</th>
                                    <th scope="col" class="relative py-2 pl-2 pr-4 text-right text-[11px] font-semibold text-slate-500 uppercase tracking-[0.18em]">Acción</th>
                                </tr>
                            </thead>
                            <tbody class="bg-white">
                                <tr x-show="customerResults.length === 0" class="border-b border-slate-100">
                                    <td colspan="4" class="py-7 text-center text-sm text-slate-500">No se encontraron clientes que coincidan.</td>
                                </tr>
                                <template x-for="customer in paginatedCustomers" :key="customer.id">
                                    <tr class="hover:bg-slate-50/80 transition-colors group cursor-pointer border-b border-slate-100" @click="selectCustomer(customer)">
                                        <td class="whitespace-nowrap py-2.5 pl-5 pr-2 text-sm font-mono text-slate-600" x-text="customer.documentNumber"></td>
                                        <td class="whitespace-nowrap px-2 py-2.5 text-sm font-medium text-slate-900 flex items-center gap-2">
                                            <div class="h-5 w-5 rounded-full bg-slate-100 flex items-center justify-center text-slate-500 text-[11px]">
                                                <i data-lucide="user" class="w-3 h-3"></i>
                                            </div>
                                            <span x-text="customer.fullName" class="truncate"></span>
                                        </td>
                                        <td class="whitespace-nowrap px-2 py-2.5 text-sm text-slate-500 font-mono" x-text="customer.phone || '—'"></td>
                                        <td class="whitespace-nowrap py-2.5 pl-2 pr-5 text-right text-sm font-medium">
                                            <button type="button" class="text-indigo-600 hover:text-indigo-900 font-semibold bg-indigo-50 px-2.5 py-1 rounded-lg group-hover:bg-indigo-100 transition-colors">
                                                Seleccionar
                                            </button>
                                        </td>
                                    </tr>
                                </template>
                            </tbody>
                        </table>
                    </div>
                    <div class="bg-slate-50 px-5 py-3 border-t border-slate-200 flex flex-col gap-2 sm:flex-row sm:items-center sm:justify-between text-sm">
                        <div class="text-sm text-slate-600">
                            <span x-text="customerResults.length > 0 ? ((customerPage - 1) * customersPerPage + 1) : 0"></span>
                            a
                            <span x-text="Math.min(customerResults.length, customerPage * customersPerPage)"></span>
                            de
                            <span x-text="customerResults.length"></span>
                            resultados
                        </div>
                        <div class="flex items-center gap-2">
                            <button type="button" @click="setCustomerPage(customerPage - 1)" :disabled="customerPage <= 1"
                                    class="rounded-xl border border-slate-200 bg-white px-3 py-2 text-sm text-slate-700 hover:bg-slate-100 disabled:opacity-50 disabled:cursor-not-allowed">
                                Anterior
                            </button>
                            <button type="button" @click="setCustomerPage(customerPage + 1)" :disabled="customerPage >= customerPageCount"
                                    class="rounded-xl border border-slate-200 bg-white px-3 py-2 text-sm text-slate-700 hover:bg-slate-100 disabled:opacity-50 disabled:cursor-not-allowed">
                                Siguiente
                            </button>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>

    <!-- Modal: Buscar Productos -->
    <div x-show="showProductModal" class="relative z-50" aria-labelledby="modal-title" role="dialog" aria-modal="true" style="display: none;">
        <div x-show="showProductModal" x-transition.opacity class="fixed inset-0 bg-slate-900/60 backdrop-blur-sm transition-opacity"></div>
        <div class="fixed inset-0 z-10 w-screen overflow-y-auto">
            <div class="flex min-h-full items-end justify-center p-4 text-center sm:items-center sm:p-0">
                <div x-show="showProductModal" x-transition.scale.95 @click.away="showProductModal = false" class="relative transform overflow-hidden rounded-2xl bg-white text-left shadow-2xl transition-all sm:my-8 sm:w-full sm:max-w-4xl flex flex-col max-h-[78vh]">
                    
                    <!-- Header -->
                    <div class="bg-slate-50 px-5 py-3 border-b border-slate-200 flex items-center justify-between">
                        <h3 class="text-lg font-semibold leading-6 text-slate-900 flex items-center gap-2">
                            <i data-lucide="package" class="w-5 h-5 text-indigo-600"></i>
                            Catálogo de Productos
                        </h3>
                        <button type="button" @click="showProductModal = false" class="text-slate-400 hover:text-slate-500 transition-colors">
                            <i data-lucide="x" class="w-6 h-6"></i>
                        </button>
                    </div>

                    <!-- Search Inputs -->
                    <div class="px-5 py-3 border-b border-slate-100 bg-white">
                        <div class="grid gap-3 sm:grid-cols-2 sm:items-end">
                            <div class="flex flex-col gap-1">
                                <label class="text-[10px] font-semibold uppercase tracking-[0.2em] text-slate-500">ID</label>
                                <div class="relative">
                                    <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                                        <i data-lucide="hash" class="h-4 w-4 text-slate-400"></i>
                                    </div>
                                    <input type="text" x-model="productIdTerm" x-ref="productSearchInput"
                                           @input.debounce.250ms="onProductIdInput()"
                                           placeholder="Ej. 0012"
                                           class="block w-full rounded-2xl border border-slate-200 py-2.5 pl-10 pr-3 text-sm text-slate-900 ring-1 ring-inset ring-slate-200 focus:ring-2 focus:ring-indigo-600 shadow-sm transition-all bg-slate-50 focus:bg-white">
                                </div>
                            </div>
                            <div class="flex flex-col gap-1">
                                <label class="text-[10px] font-semibold uppercase tracking-[0.2em] text-slate-500">Nombre</label>
                                <div class="relative">
                                    <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                                        <i data-lucide="package" class="h-4 w-4 text-slate-400"></i>
                                    </div>
                                    <input type="text" x-model="productNameTerm"
                                           @input.debounce.250ms="onProductNameInput()"
                                           placeholder="Ej. Café o Leche"
                                           class="block w-full rounded-2xl border border-slate-200 py-2.5 pl-10 pr-3 text-sm text-slate-900 ring-1 ring-inset ring-slate-200 focus:ring-2 focus:ring-indigo-600 shadow-sm transition-all bg-slate-50 focus:bg-white">
                                </div>
                            </div>
                        </div>
                    </div>

                    <!-- Table -->
                    <div class="overflow-x-auto overflow-y-auto flex-1 bg-white border border-slate-200 rounded-2xl shadow-sm p-2">
                        <table class="w-full table-auto border-collapse text-sm">
                            <thead class="bg-slate-50 sticky top-0 z-10 border-b border-slate-200">
                                <tr>
                                    <th scope="col" class="py-2 pl-4 pr-2 text-left text-[11px] font-semibold text-slate-500 uppercase tracking-[0.18em] w-16 border-r border-slate-200">ID</th>
                                    <th scope="col" class="px-2 py-2 text-left text-[11px] font-semibold text-slate-500 uppercase tracking-[0.18em] border-r border-slate-200">Producto</th>
                                    <th scope="col" class="px-2 py-2 text-right text-[11px] font-semibold text-slate-500 uppercase tracking-[0.18em] w-20 border-r border-slate-200">Precio</th>
                                    <th scope="col" class="px-2 py-2 text-right text-[11px] font-semibold text-slate-500 uppercase tracking-[0.18em] w-20 border-r border-slate-200">Stock</th>
                                    <th scope="col" class="relative py-2 pl-2 pr-4 text-right text-[11px] font-semibold text-slate-500 uppercase tracking-[0.18em] w-24">Acción</th>
                                </tr>
                            </thead>
                            <tbody class="bg-white">
                                <tr x-show="productResults.length === 0" class="border-b border-slate-100">
                                    <td colspan="5" class="py-7 text-center text-sm text-slate-500">No se encontraron productos que coincidan.</td>
                                </tr>
                                <template x-for="product in paginatedProducts" :key="product.id">
                                    <tr class="hover:bg-slate-50/80 transition-colors group border-b border-slate-100">
                                        <td class="whitespace-nowrap py-2.5 pl-5 pr-2 text-sm font-mono text-slate-500" x-text="'#' + String(product.id).padStart(4, '0')"></td>
                                        <td class="whitespace-nowrap px-2 py-2.5 text-sm font-medium text-slate-900 flex items-center gap-2">
                                            <div class="h-5 w-5 rounded bg-slate-100 flex items-center justify-center text-slate-400 border border-slate-200">
                                                <i data-lucide="box" class="w-3 h-3"></i>
                                            </div>
                                            <span x-text="product.name" class="truncate"></span>
                                        </td>
                                        <td class="whitespace-nowrap px-2 py-2.5 text-sm text-slate-900 font-bold font-mono text-right" x-text="'$' + product.unitPrice.toFixed(2)"></td>
                                        <td class="whitespace-nowrap px-2 py-2.5 text-sm text-right">
                                            <span class="inline-flex items-center rounded-full px-2 py-0.5 text-[11px] font-medium font-mono"
                                                  :class="product.stock > 5 ? 'bg-emerald-50 text-emerald-700 ring-1 ring-inset ring-emerald-600/20' : (product.stock > 0 ? 'bg-amber-50 text-amber-700 ring-1 ring-inset ring-amber-600/20' : 'bg-red-50 text-red-700 ring-1 ring-inset ring-red-600/20')">
                                                <span x-text="product.stock > 0 ? product.stock : 'Agotado'"></span>
                                            </span>
                                        </td>
                                        <td class="whitespace-nowrap py-2.5 pl-2 pr-5 text-right text-sm font-medium">
                                            <button type="button" @click="addToCart(product)" :disabled="product.stock <= 0"
                                                    class="inline-flex items-center justify-center gap-1 rounded-lg px-2.5 py-1 text-xs font-semibold shadow-sm transition-colors"
                                                    :class="product.stock > 0 ? 'bg-indigo-600 text-white hover:bg-indigo-500' : 'bg-slate-100 text-slate-400 cursor-not-allowed'">
                                                <i data-lucide="plus" class="w-3 h-3"></i>
                                                Añadir
                                            </button>
                                        </td>
                                    </tr>
                                </template>
                            </tbody>
                        </table>
                    </div>
                    <div class="bg-slate-50 px-5 py-3 border-t border-slate-200 flex flex-col gap-2 sm:flex-row sm:items-center sm:justify-between text-sm">
                        <div class="text-sm text-slate-600">
                            <span x-text="productResults.length > 0 ? ((productPage - 1) * productsPerPage + 1) : 0"></span>
                            a
                            <span x-text="Math.min(productResults.length, productPage * productsPerPage)"></span>
                            de
                            <span x-text="productResults.length"></span>
                            resultados
                        </div>
                        <div class="flex items-center gap-2">
                            <button type="button" @click="setProductPage(productPage - 1)" :disabled="productPage <= 1"
                                    class="rounded-xl border border-slate-200 bg-white px-3 py-2 text-sm text-slate-700 hover:bg-slate-100 disabled:opacity-50 disabled:cursor-not-allowed">
                                Anterior
                            </button>
                            <button type="button" @click="setProductPage(productPage + 1)" :disabled="productPage >= productPageCount"
                                    class="rounded-xl border border-slate-200 bg-white px-3 py-2 text-sm text-slate-700 hover:bg-slate-100 disabled:opacity-50 disabled:cursor-not-allowed">
                                Siguiente
                            </button>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>

</div>

@push('scripts')
<script>
// Datos inyectados desde el Backend
const allCustomers = {!! json_encode($customers->map(fn($c) => ['id' => $c->CustomerId, 'documentNumber' => $c->DocumentNumber, 'fullName' => $c->LastName . ', ' . $c->FirstName, 'phone' => $c->Phone, 'email' => $c->Email])->values()->all()) !!};
const allProducts = {!! json_encode(array_map(fn($p) => ['id' => $p->getProductId(), 'name' => $p->getName(), 'unitPrice' => $p->getPrice(), 'stock' => $p->getStock()], $products)) !!};

document.addEventListener('alpine:init', () => {
    Alpine.data('posSystem', () => ({
        showCustomerModal: false,
        showProductModal: false,

        selectedCustomer: null,

        customerDocumentTerm: '',
        customerNameTerm: '',
        customerPage: 1,
        customersPerPage: 5,

        productIdTerm: '',
        productNameTerm: '',
        productPage: 1,
        productsPerPage: 5,

        customersDB: allCustomers,
        productsDB: allProducts,

        cart: [],
        paymentMethodId: '',

        get customerResults() {
            if (this.customerDocumentTerm.trim() !== '') {
                const term = this.customerDocumentTerm.toLowerCase();
                return this.customersDB.filter(c => c.documentNumber.toLowerCase().includes(term));
            }

            if (this.customerNameTerm.trim() !== '') {
                const term = this.customerNameTerm.toLowerCase();
                return this.customersDB.filter(c => c.fullName.toLowerCase().includes(term));
            }

            return this.customersDB;
        },

        get customerPageCount() {
            return Math.max(1, Math.ceil(this.customerResults.length / this.customersPerPage));
        },

        get paginatedCustomers() {
            return this.customerResults.slice((this.customerPage - 1) * this.customersPerPage, this.customerPage * this.customersPerPage);
        },

        get productResults() {
            if (this.productIdTerm.trim() !== '') {
                const term = this.productIdTerm.trim();
                return this.productsDB.filter(p => String(p.id).includes(term));
            }

            if (this.productNameTerm.trim() !== '') {
                const term = this.productNameTerm.toLowerCase();
                return this.productsDB.filter(p => p.name.toLowerCase().includes(term));
            }

            return this.productsDB;
        },

        get productPageCount() {
            return Math.max(1, Math.ceil(this.productResults.length / this.productsPerPage));
        },

        get paginatedProducts() {
            return this.productResults.slice((this.productPage - 1) * this.productsPerPage, this.productPage * this.productsPerPage);
        },

        init() {
            this.$watch('showCustomerModal', val => { if (val) this.$nextTick(() => lucide.createIcons()) });
            this.$watch('showProductModal', val => { if (val) this.$nextTick(() => lucide.createIcons()) });
            this.$watch('cart', () => this.$nextTick(() => lucide.createIcons()));
            this.$watch('selectedCustomer', () => this.$nextTick(() => lucide.createIcons()));
        },

        onCustomerDocumentInput() {
            this.customerNameTerm = '';
            this.customerPage = 1;
        },

        onCustomerNameInput() {
            this.customerDocumentTerm = '';
            this.customerPage = 1;
        },

        onProductIdInput() {
            this.productNameTerm = '';
            this.productPage = 1;
        },

        onProductNameInput() {
            this.productIdTerm = '';
            this.productPage = 1;
        },

        setCustomerPage(page) {
            this.customerPage = Math.min(Math.max(page, 1), this.customerPageCount);
        },

        setProductPage(page) {
            this.productPage = Math.min(Math.max(page, 1), this.productPageCount);
        },

        selectCustomer(customer) {
            this.selectedCustomer = customer;
            this.showCustomerModal = false;
            this.customerDocumentTerm = '';
            this.customerNameTerm = '';
        },

        removeCustomer() {
            this.selectedCustomer = null;
        },

        get isValid() {
            return this.selectedCustomer !== null &&
                   this.cart.length > 0 &&
                   this.paymentMethodId !== '';
        },

        addToCart(product) {
            if (product.stock <= 0) {
                this.showToast('Producto sin stock disponible', 'error');
                return;
            }

            const existing = this.cart.find(i => i.productId === product.id);
            if (existing) {
                if (existing.quantity + 1 > product.stock) {
                    this.showToast(`Stock máximo de ${product.stock} alcanzado para ${product.name}.`, 'warning');
                    return;
                }
                existing.quantity += 1;
            } else {
                this.cart.push({
                    productId: product.id,
                    name: product.name,
                    unitPrice: product.unitPrice,
                    stock: product.stock,
                    quantity: 1
                });
                this.showToast(`${product.name} agregado al carrito`, 'success');
            }
        },

        updateQuantity(item) {
            if (item.quantity > item.stock) {
                item.quantity = item.stock;
                this.showToast(`Solo hay ${item.stock} unidades en stock.`, 'warning');
            }
            if (item.quantity < 1) {
                item.quantity = 1;
            }
        },

        removeFromCart(productId) {
            this.cart = this.cart.filter(i => i.productId !== productId);
        },

        get subtotal() {
            return this.cart.reduce((sum, item) => sum + item.quantity * item.unitPrice, 0);
        },

        submitForm() {
            if (!this.isValid) return;
            document.getElementById('saleForm').submit();
        },

        showToast(msg, type = 'error') {
            if (typeof Swal !== 'undefined') {
                Swal.fire({
                    toast: true,
                    position: 'top-end',
                    icon: type,
                    title: msg,
                    showConfirmButton: false,
                    timer: 3000,
                    timerProgressBar: true,
                    customClass: {
                        popup: 'rounded-xl shadow-lg border border-slate-100',
                        title: 'text-sm font-medium text-slate-700'
                    }
                });
            } else {
                alert(msg);
            }
        }
    }));
});
</script>
@endpush
@endsection
