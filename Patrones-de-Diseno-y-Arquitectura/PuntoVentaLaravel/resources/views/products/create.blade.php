@extends('layouts.app')
@section('title', 'Nuevo Producto')

@section('content')
<!-- Contenido falso de fondo para dar la ilusión de Modal Contextual sobre el Index -->
<div class="sm:flex sm:items-center sm:justify-between mb-8 opacity-40 blur-sm pointer-events-none select-none">
    <div>
        <h2 class="text-base font-semibold leading-6 text-slate-900 flex items-center">
            <i data-lucide="package" class="w-5 h-5 mr-2 text-indigo-500"></i>
            Inventario General
        </h2>
        <p class="mt-2 text-sm text-slate-600">Gestión de catálogo, precios y existencias.</p>
    </div>
</div>

<!-- Modal Overlay -->
<div class="fixed inset-0 z-50 flex items-center justify-center p-4 sm:p-0 bg-slate-900/40 backdrop-blur-sm transition-opacity" x-data="{ isSubmitting: false, hasErrors: {{ $errors->any() ? 'true' : 'false' }} }">
    
    <div class="relative transform overflow-hidden rounded-2xl bg-white text-left shadow-2xl transition-all sm:my-8 sm:w-full sm:max-w-2xl"
         :class="{ 'animate-shake': hasErrors }">
         
        <!-- Header -->
        <div class="bg-white px-4 py-5 border-b border-slate-100 sm:px-6 flex justify-between items-center">
            <div class="flex items-center gap-3">
                <div class="flex h-10 w-10 flex-shrink-0 items-center justify-center rounded-full bg-indigo-50">
                    <i data-lucide="package-plus" class="h-5 w-5 text-indigo-600" aria-hidden="true"></i>
                </div>
                <h3 class="text-lg font-semibold leading-6 text-slate-900" id="modal-title">Registrar Nuevo Producto</h3>
            </div>
            <button type="button" onclick="window.location='{{ route('products.index') }}'" class="text-slate-400 hover:text-slate-500 transition-colors">
                <i data-lucide="x" class="h-6 w-6"></i>
            </button>
        </div>

        <form method="POST" action="{{ route('products.store') }}" @submit="isSubmitting = true; hasErrors = false;">
            @csrf
            
            @if($errors->any())
                <div class="bg-red-50 p-4 border-b border-red-100 flex items-start">
                    <i data-lucide="alert-triangle" class="h-5 w-5 text-red-400 mr-2 flex-shrink-0"></i>
                    <p class="text-sm text-red-700 font-medium">Por favor, corrige los errores en el formulario para continuar.</p>
                </div>
            @endif

            <div class="px-4 py-6 sm:p-6">
                <!-- Grid System -->
                <div class="grid grid-cols-1 gap-x-6 gap-y-6 sm:grid-cols-12">
                    
                    <div class="sm:col-span-12">
                        <label for="name" class="block text-sm font-medium leading-6 text-slate-900">Nombre del Producto</label>
                        <div class="relative mt-2 rounded-md shadow-sm">
                            <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                                <i data-lucide="tag" class="h-4 w-4 text-slate-400"></i>
                            </div>
                            <input type="text" name="name" id="name" value="{{ old('name') }}" maxlength="150" required placeholder="Ej: Mouse Inalámbrico Logitech"
                                   class="block w-full rounded-md border-0 py-2.5 pl-10 text-slate-900 ring-1 ring-inset {{ $errors->has('name') ? 'ring-red-300 focus:ring-red-500' : 'ring-slate-300 focus:ring-indigo-600' }} placeholder:text-slate-400 focus:ring-2 focus:ring-inset sm:text-sm sm:leading-6 transition-all">
                        </div>
                        @error('name') <p class="mt-1 text-xs text-red-500">{{ $message }}</p> @enderror
                    </div>

                    <div class="sm:col-span-6">
                        <label for="price" class="block text-sm font-medium leading-6 text-slate-900">Precio de Venta</label>
                        <div class="relative mt-2 rounded-md shadow-sm">
                            <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                                <span class="text-slate-500 sm:text-sm font-bold">$</span>
                            </div>
                            <input type="number" name="price" id="price" value="{{ old('price') }}" step="0.01" min="0.01" max="1000000" required placeholder="0.00"
                                   class="block w-full rounded-md border-0 py-2.5 pl-8 pr-12 text-slate-900 ring-1 ring-inset {{ $errors->has('price') ? 'ring-red-300 focus:ring-red-500' : 'ring-slate-300 focus:ring-indigo-600' }} placeholder:text-slate-400 focus:ring-2 focus:ring-inset sm:text-sm sm:leading-6 transition-all font-mono">
                            <div class="pointer-events-none absolute inset-y-0 right-0 flex items-center pr-3">
                                <span class="text-slate-500 sm:text-sm">USD</span>
                            </div>
                        </div>
                        @error('price') <p class="mt-1 text-xs text-red-500">{{ $message }}</p> @enderror
                    </div>

                    <div class="sm:col-span-6">
                        <label for="stock" class="block text-sm font-medium leading-6 text-slate-900">Stock Inicial</label>
                        <div class="relative mt-2 rounded-md shadow-sm">
                            <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                                <i data-lucide="layers" class="h-4 w-4 text-slate-400"></i>
                            </div>
                            <input type="number" name="stock" id="stock" value="{{ old('stock', 0) }}" min="0" max="100000" required
                                   class="block w-full rounded-md border-0 py-2.5 pl-10 pr-16 text-slate-900 ring-1 ring-inset {{ $errors->has('stock') ? 'ring-red-300 focus:ring-red-500' : 'ring-slate-300 focus:ring-indigo-600' }} placeholder:text-slate-400 focus:ring-2 focus:ring-inset sm:text-sm sm:leading-6 transition-all font-mono">
                            <div class="pointer-events-none absolute inset-y-0 right-0 flex items-center pr-3">
                                <span class="text-slate-500 sm:text-sm">Unidades</span>
                            </div>
                        </div>
                        @error('stock') <p class="mt-1 text-xs text-red-500">{{ $message }}</p> @enderror
                    </div>

                </div>
            </div>
            
            <!-- Sticky Footer -->
            <div class="bg-slate-50 px-4 py-4 sm:flex sm:flex-row-reverse sm:px-6 rounded-b-2xl border-t border-slate-200">
                <button type="submit" :disabled="isSubmitting"
                        class="inline-flex w-full justify-center rounded-xl bg-indigo-600 px-6 py-2.5 text-sm font-semibold text-white shadow-sm hover:bg-indigo-500 hover:shadow-md sm:ml-3 sm:w-auto transition-all disabled:opacity-70 disabled:cursor-not-allowed">
                    <svg x-show="isSubmitting" style="display: none;" class="animate-spin -ml-1 mr-2 h-4 w-4 text-white" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
                        <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
                        <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
                    </svg>
                    <span x-text="isSubmitting ? 'Guardando...' : 'Guardar Producto'"></span>
                </button>
                <button type="button" onclick="window.location='{{ route('products.index') }}'"
                        class="mt-3 inline-flex w-full justify-center rounded-xl bg-white px-6 py-2.5 text-sm font-semibold text-slate-900 shadow-sm ring-1 ring-inset ring-slate-300 hover:bg-slate-50 sm:mt-0 sm:w-auto transition-all">
                    Cancelar
                </button>
            </div>
        </form>
    </div>
</div>
@endsection
