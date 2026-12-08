@extends('layouts.app')
@section('title', 'Productos')
@section('header_title', 'Catálogo de Productos')

@section('content')
<div class="sm:flex sm:items-center sm:justify-between mb-8">
    <div>
        <h2 class="text-base font-semibold leading-6 text-slate-900 flex items-center">
            <i data-lucide="package" class="w-5 h-5 mr-2 text-indigo-500"></i>
            Inventario General
        </h2>
        <p class="mt-2 text-sm text-slate-600">Gestión de catálogo, precios y existencias.</p>
    </div>
    <div class="mt-4 sm:mt-0 sm:ml-16 sm:flex-none">
        <a href="{{ route('products.create') }}" 
           class="inline-flex items-center justify-center rounded-xl bg-indigo-600 px-4 py-2 text-sm font-semibold text-white shadow-sm hover:bg-indigo-500 hover:shadow-md focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-indigo-600 transition-all duration-200">
            <i data-lucide="plus" class="-ml-1 mr-2 h-4 w-4"></i>
            Nuevo Producto
        </a>
    </div>
</div>

<div class="mt-8 flow-root">
    <div class="-mx-4 -my-2 overflow-x-auto sm:-mx-6 lg:-mx-8">
        <div class="inline-block min-w-full py-2 align-middle sm:px-6 lg:px-8">
            <div class="overflow-hidden shadow-sm ring-1 ring-slate-200 sm:rounded-xl bg-white">
                <table class="min-w-full divide-y divide-slate-200">
                    <thead class="bg-slate-50 sticky top-0 z-10">
                        <tr>
                            <th scope="col" class="py-3 pl-4 pr-3 text-left text-xs font-bold text-slate-500 uppercase tracking-wider sm:pl-6 group cursor-pointer hover:bg-slate-100 transition-colors w-24">
                                <div class="flex items-center">
                                    ID
                                    <i data-lucide="arrow-up-down" class="ml-1 w-3 h-3 text-slate-400 opacity-0 group-hover:opacity-100 transition-opacity"></i>
                                </div>
                            </th>
                            <th scope="col" class="px-3 py-3 text-left text-xs font-bold text-slate-500 uppercase tracking-wider group cursor-pointer hover:bg-slate-100 transition-colors">
                                <div class="flex items-center">
                                    Nombre / Descripción
                                    <i data-lucide="arrow-up-down" class="ml-1 w-3 h-3 text-slate-400 opacity-0 group-hover:opacity-100 transition-opacity"></i>
                                </div>
                            </th>
                            <th scope="col" class="px-3 py-3 text-right text-xs font-bold text-slate-500 uppercase tracking-wider group cursor-pointer hover:bg-slate-100 transition-colors w-32">
                                <div class="flex items-center justify-end">
                                    Precio
                                    <i data-lucide="arrow-up-down" class="ml-1 w-3 h-3 text-slate-400 opacity-0 group-hover:opacity-100 transition-opacity"></i>
                                </div>
                            </th>
                            <th scope="col" class="py-3 pl-3 pr-4 sm:pr-6 text-right text-xs font-bold text-slate-500 uppercase tracking-wider w-40">
                                Stock Disponible
                            </th>
                        </tr>
                    </thead>
                    <tbody class="divide-y divide-slate-100 bg-white">
                        @forelse($products as $product)
                        <tr class="hover:bg-slate-50 transition-colors duration-150 group">
                            <td class="whitespace-nowrap py-3.5 pl-4 pr-3 text-sm font-medium text-slate-900 sm:pl-6 font-mono text-slate-500">
                                #{{ str_pad($product->getProductId(), 4, '0', STR_PAD_LEFT) }}
                            </td>
                            <td class="whitespace-nowrap px-3 py-3.5 text-sm font-medium text-slate-900">
                                <div class="flex items-center">
                                    <div class="h-8 w-8 rounded bg-slate-100 border border-slate-200 flex items-center justify-center mr-3 text-slate-400">
                                        <i data-lucide="box" class="h-4 w-4"></i>
                                    </div>
                                    {{ $product->getName() }}
                                </div>
                            </td>
                            <td class="whitespace-nowrap px-3 py-3.5 text-sm font-medium text-slate-900 text-right font-mono">
                                $ {{ number_format($product->getPrice(), 2) }}
                            </td>
                            <td class="whitespace-nowrap py-3.5 pl-3 pr-4 sm:pr-6 text-sm text-right">
                                @if($product->getStock() > 10)
                                    <span class="inline-flex items-center rounded-full bg-emerald-50 px-2.5 py-0.5 text-xs font-medium text-emerald-700 ring-1 ring-inset ring-emerald-600/20 font-mono">
                                        {{ $product->getStock() }}
                                    </span>
                                @elseif($product->getStock() > 0)
                                    <span class="inline-flex items-center rounded-full bg-amber-50 px-2.5 py-0.5 text-xs font-medium text-amber-700 ring-1 ring-inset ring-amber-600/20 font-mono">
                                        {{ $product->getStock() }}
                                        <i data-lucide="alert-circle" class="ml-1 w-3 h-3 text-amber-500"></i>
                                    </span>
                                @else
                                    <span class="inline-flex items-center rounded-full bg-red-50 px-2.5 py-0.5 text-xs font-medium text-red-700 ring-1 ring-inset ring-red-600/20">
                                        Agotado
                                    </span>
                                @endif
                            </td>
                        </tr>
                        @empty
                        <tr>
                            <td colspan="4" class="px-3 py-14 text-center text-sm text-slate-500">
                                <div class="mx-auto h-12 w-12 text-slate-300 flex items-center justify-center bg-slate-50 rounded-full mb-3 ring-8 ring-white shadow-sm">
                                    <i data-lucide="package-open" class="h-6 w-6"></i>
                                </div>
                                <h3 class="mt-2 text-sm font-semibold text-slate-900">No hay productos</h3>
                                <p class="mt-1 text-sm text-slate-500">Agrega productos para comenzar a vender.</p>
                            </td>
                        </tr>
                        @endforelse
                    </tbody>
                </table>
                
                <!-- Pagination Footer -->
                @if(count($products) > 0)
                <div class="flex items-center justify-between border-t border-slate-200 bg-white px-4 py-3 sm:px-6">
                    <div class="hidden sm:flex sm:flex-1 sm:items-center sm:justify-between">
                        <div>
                            <p class="text-sm text-slate-700">
                                Mostrando <span class="font-medium text-slate-900">1</span> a <span class="font-medium text-slate-900">{{ count($products) }}</span> de <span class="font-medium text-slate-900">{{ count($products) }}</span> resultados
                            </p>
                        </div>
                        <div>
                            <nav class="isolate inline-flex -space-x-px rounded-md shadow-sm" aria-label="Pagination">
                                <a href="#" class="relative inline-flex items-center rounded-l-md px-2 py-2 text-slate-400 ring-1 ring-inset ring-slate-300 hover:bg-slate-50 focus:z-20 focus:outline-offset-0">
                                    <span class="sr-only">Anterior</span>
                                    <i data-lucide="chevron-left" class="h-4 w-4" aria-hidden="true"></i>
                                </a>
                                <a href="#" aria-current="page" class="relative z-10 inline-flex items-center bg-indigo-600 px-4 py-2 text-sm font-semibold text-white focus:z-20 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-indigo-600">1</a>
                                <a href="#" class="relative inline-flex items-center rounded-r-md px-2 py-2 text-slate-400 ring-1 ring-inset ring-slate-300 hover:bg-slate-50 focus:z-20 focus:outline-offset-0">
                                    <span class="sr-only">Siguiente</span>
                                    <i data-lucide="chevron-right" class="h-4 w-4" aria-hidden="true"></i>
                                </a>
                            </nav>
                        </div>
                    </div>
                </div>
                @endif
            </div>
        </div>
    </div>
</div>
@endsection
