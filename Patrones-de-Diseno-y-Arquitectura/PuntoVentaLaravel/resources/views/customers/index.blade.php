@extends('layouts.app')
@section('title', 'Clientes')
@section('header_title', 'Directorio de Clientes')

@section('content')
<div class="sm:flex sm:items-center sm:justify-between mb-8">
    <div>
        <h2 class="text-base font-semibold leading-6 text-slate-900 flex items-center">
            <i data-lucide="users" class="w-5 h-5 mr-2 text-indigo-500"></i>
            Listado de Clientes
        </h2>
        <p class="mt-2 text-sm text-slate-600">Administración del directorio de clientes y sus datos de facturación.</p>
    </div>
    <div class="mt-4 sm:mt-0 sm:ml-16 sm:flex-none">
        <a href="{{ route('customers.create') }}" 
           class="inline-flex items-center justify-center rounded-xl bg-indigo-600 px-4 py-2 text-sm font-semibold text-white shadow-sm hover:bg-indigo-500 hover:shadow-md focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-indigo-600 transition-all duration-200">
            <i data-lucide="plus" class="-ml-1 mr-2 h-4 w-4"></i>
            Nuevo Cliente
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
                            <th scope="col" class="py-3 pl-4 pr-3 text-left text-xs font-bold text-slate-500 uppercase tracking-wider sm:pl-6 group cursor-pointer hover:bg-slate-100 transition-colors">
                                <div class="flex items-center">
                                    ID
                                    <i data-lucide="arrow-up-down" class="ml-1 w-3 h-3 text-slate-400 opacity-0 group-hover:opacity-100 transition-opacity"></i>
                                </div>
                            </th>
                            <th scope="col" class="px-3 py-3 text-left text-xs font-bold text-slate-500 uppercase tracking-wider group cursor-pointer hover:bg-slate-100 transition-colors">
                                <div class="flex items-center">
                                    Documento
                                    <i data-lucide="arrow-up-down" class="ml-1 w-3 h-3 text-slate-400 opacity-0 group-hover:opacity-100 transition-opacity"></i>
                                </div>
                            </th>
                            <th scope="col" class="px-3 py-3 text-left text-xs font-bold text-slate-500 uppercase tracking-wider group cursor-pointer hover:bg-slate-100 transition-colors">
                                <div class="flex items-center">
                                    Nombre Completo
                                    <i data-lucide="arrow-up-down" class="ml-1 w-3 h-3 text-slate-400 opacity-0 group-hover:opacity-100 transition-opacity"></i>
                                </div>
                            </th>
                            <th scope="col" class="px-3 py-3 text-right text-xs font-bold text-slate-500 uppercase tracking-wider">
                                Teléfono
                            </th>
                            <th scope="col" class="px-3 py-3 text-left text-xs font-bold text-slate-500 uppercase tracking-wider">
                                Email
                            </th>
                            <th scope="col" class="py-3 pl-3 pr-4 sm:pr-6 text-left text-xs font-bold text-slate-500 uppercase tracking-wider">
                                Ciudad
                            </th>
                        </tr>
                    </thead>
                    <tbody class="divide-y divide-slate-100 bg-white">
                        @forelse($customers as $customer)
                        <tr class="hover:bg-slate-50 transition-colors duration-150 group">
                            <td class="whitespace-nowrap py-3.5 pl-4 pr-3 text-sm font-medium text-slate-900 sm:pl-6 font-mono">
                                {{ str_pad($customer->getCustomerId(), 4, '0', STR_PAD_LEFT) }}
                            </td>
                            <td class="whitespace-nowrap px-3 py-3.5 text-sm text-slate-600 font-mono">
                                {{ $customer->getDocumentNumber() }}
                            </td>
                            <td class="whitespace-nowrap px-3 py-3.5 text-sm font-medium text-slate-900 flex items-center">
                                <div class="h-6 w-6 rounded-full bg-indigo-50 flex items-center justify-center mr-3 text-indigo-600 font-bold text-xs">
                                    {{ substr($customer->getFirstName(), 0, 1) }}{{ substr($customer->getLastName(), 0, 1) }}
                                </div>
                                {{ $customer->getFullName() }}
                            </td>
                            <td class="whitespace-nowrap px-3 py-3.5 text-sm text-slate-600 font-mono text-right">
                                {{ $customer->getPhone() ?? '—' }}
                            </td>
                            <td class="whitespace-nowrap px-3 py-3.5 text-sm text-slate-600">
                                @if($customer->getEmail())
                                    <a href="mailto:{{ $customer->getEmail() }}" class="text-indigo-600 hover:text-indigo-900 inline-flex items-center">
                                        <i data-lucide="mail" class="w-3.5 h-3.5 mr-1"></i>
                                        {{ $customer->getEmail() }}
                                    </a>
                                @else
                                    —
                                @endif
                            </td>
                            <td class="whitespace-nowrap py-3.5 pl-3 pr-4 sm:pr-6 text-sm text-slate-600">
                                @if($customer->getCity())
                                    <span class="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium bg-slate-100 text-slate-800">
                                        {{ $customer->getCity() }}
                                    </span>
                                @else
                                    —
                                @endif
                            </td>
                        </tr>
                        @empty
                        <tr>
                            <td colspan="6" class="px-3 py-14 text-center text-sm text-slate-500">
                                <div class="mx-auto h-12 w-12 text-slate-300 flex items-center justify-center bg-slate-50 rounded-full mb-3 ring-8 ring-white shadow-sm">
                                    <i data-lucide="user-x" class="h-6 w-6"></i>
                                </div>
                                <h3 class="mt-2 text-sm font-semibold text-slate-900">No hay clientes</h3>
                                <p class="mt-1 text-sm text-slate-500">No se encontraron clientes en el sistema.</p>
                            </td>
                        </tr>
                        @endforelse
                    </tbody>
                </table>
                
                <!-- Pagination Footer -->
                @if(count($customers) > 0)
                <div class="flex items-center justify-between border-t border-slate-200 bg-white px-4 py-3 sm:px-6">
                    <div class="hidden sm:flex sm:flex-1 sm:items-center sm:justify-between">
                        <div>
                            <p class="text-sm text-slate-700">
                                Mostrando <span class="font-medium text-slate-900">1</span> a <span class="font-medium text-slate-900">{{ count($customers) }}</span> de <span class="font-medium text-slate-900">{{ count($customers) }}</span> resultados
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
