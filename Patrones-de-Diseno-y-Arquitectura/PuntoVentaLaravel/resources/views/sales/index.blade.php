@extends('layouts.app')
@section('title', 'Ventas')
@section('header_title', 'Gestión de Ventas')

@section('content')
<div class="sm:flex sm:items-center sm:justify-between mb-8">
    <div>
        <h2 class="text-base font-semibold leading-6 text-slate-900 flex items-center">
            <i data-lucide="shopping-cart" class="w-5 h-5 mr-2 text-indigo-500"></i>
            Historial de Transacciones
        </h2>
        <p class="mt-2 text-sm text-slate-600">Registro de ventas, descargas de facturación y anulaciones.</p>
    </div>
    <div class="mt-4 sm:mt-0 sm:ml-16 sm:flex-none">
        <a href="{{ route('sales.create') }}" 
           class="inline-flex items-center justify-center rounded-xl bg-indigo-600 px-4 py-2 text-sm font-semibold text-white shadow-sm hover:bg-indigo-500 hover:shadow-md focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-indigo-600 transition-all duration-200">
            <i data-lucide="plus" class="-ml-1 mr-2 h-4 w-4"></i>
            Ir a Ventas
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
                            <th scope="col" class="py-3 pl-4 pr-3 text-left text-xs font-bold text-slate-500 uppercase tracking-wider sm:pl-6 w-24">
                                <div class="flex items-center group cursor-pointer hover:text-slate-700 transition-colors">
                                    ID
                                    <i data-lucide="arrow-up-down" class="ml-1 w-3 h-3 text-slate-400 opacity-0 group-hover:opacity-100 transition-opacity"></i>
                                </div>
                            </th>
                            <th scope="col" class="px-3 py-3 text-left text-xs font-bold text-slate-500 uppercase tracking-wider">
                                Cliente ID
                            </th>
                            <th scope="col" class="px-3 py-3 text-left text-xs font-bold text-slate-500 uppercase tracking-wider">
                                Fecha
                            </th>
                            <th scope="col" class="px-3 py-3 text-right text-xs font-bold text-slate-500 uppercase tracking-wider">
                                Subtotal
                            </th>
                            <th scope="col" class="px-3 py-3 text-right text-xs font-bold text-slate-500 uppercase tracking-wider">
                                Total
                            </th>
                            <th scope="col" class="px-3 py-3 text-center text-xs font-bold text-slate-500 uppercase tracking-wider">
                                Estado
                            </th>
                            <th scope="col" class="py-3 pl-3 pr-4 sm:pr-6 text-right text-xs font-bold text-slate-500 uppercase tracking-wider">
                                Acciones
                            </th>
                        </tr>
                    </thead>
                    <tbody class="divide-y divide-slate-100 bg-white">
                        @forelse($sales as $sale)
                        <tr class="hover:bg-slate-50 transition-colors duration-150 {{ $sale->isVoided() ? 'opacity-60 bg-slate-50/50' : 'group' }}">
                            <td class="whitespace-nowrap py-3.5 pl-4 pr-3 text-sm font-medium text-slate-900 sm:pl-6 font-mono text-slate-500">
                                #{{ str_pad($sale->getSaleId(), 5, '0', STR_PAD_LEFT) }}
                            </td>
                            <td class="whitespace-nowrap px-3 py-3.5 text-sm text-slate-600 font-mono">
                                {{ $sale->getCustomerId() }}
                            </td>
                            <td class="whitespace-nowrap px-3 py-3.5 text-sm text-slate-600 flex items-center">
                                <i data-lucide="calendar" class="w-3.5 h-3.5 mr-1.5 text-slate-400"></i>
                                {{ $sale->getSaleDate()->format('d M, Y H:i') }}
                            </td>
                            <td class="whitespace-nowrap px-3 py-3.5 text-sm text-slate-600 text-right font-mono">
                                $ {{ number_format($sale->getSubtotal(), 2) }}
                            </td>
                            <td class="whitespace-nowrap px-3 py-3.5 text-sm font-bold text-slate-900 text-right font-mono">
                                $ {{ number_format($sale->getTotal(), 2) }}
                            </td>
                            <td class="whitespace-nowrap px-3 py-3.5 text-sm text-center">
                                @if($sale->isCompleted())
                                    <span class="inline-flex items-center rounded-full bg-emerald-50 px-2.5 py-0.5 text-xs font-medium text-emerald-700 ring-1 ring-inset ring-emerald-600/20">
                                        <i data-lucide="check-circle-2" class="w-3 h-3 mr-1"></i>
                                        Completada
                                    </span>
                                @else
                                    <span class="inline-flex items-center rounded-full bg-red-50 px-2.5 py-0.5 text-xs font-medium text-red-700 ring-1 ring-inset ring-red-600/10">
                                        <i data-lucide="x-circle" class="w-3 h-3 mr-1"></i>
                                        Anulada
                                    </span>
                                @endif
                            </td>
                            <td class="whitespace-nowrap py-3.5 pl-3 pr-4 text-right text-sm font-medium sm:pr-6">
                                <div class="flex items-center justify-end gap-2">
                                    <a href="{{ route('invoices.pdf', $sale->getSaleId()) }}" title="Descargar PDF"
                                       class="text-indigo-600 hover:text-indigo-900 bg-indigo-50 hover:bg-indigo-100 p-1.5 rounded-md transition-colors">
                                        <i data-lucide="file-text" class="w-4 h-4"></i>
                                    </a>
                                    <a href="{{ route('invoices.xml', $sale->getSaleId()) }}" title="Descargar XML"
                                       class="text-amber-600 hover:text-amber-900 bg-amber-50 hover:bg-amber-100 p-1.5 rounded-md transition-colors">
                                        <i data-lucide="file-code" class="w-4 h-4"></i>
                                    </a>
                                    @if($sale->isCompleted())
                                        <form method="POST" action="{{ route('sales.void', $sale->getSaleId()) }}" class="inline m-0 p-0">
                                            @csrf
                                            <button type="button" 
                                                    onclick="confirmVoidSale(this)"
                                                    title="Anular Factura"
                                                    class="text-red-600 hover:text-red-900 bg-red-50 hover:bg-red-100 p-1.5 rounded-md transition-colors">
                                                <i data-lucide="trash-2" class="w-4 h-4"></i>
                                            </button>
                                        </form>
                                    @else
                                        <div class="w-7 h-7"></div>
                                    @endif
                                </div>
                            </td>
                        </tr>
                        @empty
                        <tr>
                            <td colspan="7" class="px-3 py-14 text-center text-sm text-slate-500">
                                <div class="mx-auto h-12 w-12 text-slate-300 flex items-center justify-center bg-slate-50 rounded-full mb-3 ring-8 ring-white shadow-sm">
                                    <i data-lucide="receipt" class="h-6 w-6"></i>
                                </div>
                                <h3 class="mt-2 text-sm font-semibold text-slate-900">No hay ventas</h3>
                                <p class="mt-1 text-sm text-slate-500">No se encontraron registros de ventas en el sistema.</p>
                            </td>
                        </tr>
                        @endforelse
                    </tbody>
                </table>

                <!-- Pagination Footer -->
                @if(count($sales) > 0)
                <div class="flex items-center justify-between border-t border-slate-200 bg-white px-4 py-3 sm:px-6">
                    <div class="hidden sm:flex sm:flex-1 sm:items-center sm:justify-between">
                        <div>
                            <p class="text-sm text-slate-700">
                                Mostrando <span class="font-medium text-slate-900">1</span> a <span class="font-medium text-slate-900">{{ count($sales) }}</span> de <span class="font-medium text-slate-900">{{ count($sales) }}</span> resultados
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

@push('scripts')
<script>
    function confirmVoidSale(button) {
        window.Swal.fire({
            title: '¿Confirmar anulación?',
            text: 'Esta acción restaurará el stock de los productos. No se puede deshacer.',
            icon: 'warning',
            showCancelButton: true,
            confirmButtonColor: '#ef4444',
            cancelButtonColor: '#64748b',
            confirmButtonText: 'Sí, anular factura',
            cancelButtonText: 'Cancelar',
            reverseButtons: true
        }).then((result) => {
            if (result.isConfirmed) {
                button.closest('form').submit();
            }
        });
    }
</script>
@endpush
@endsection
