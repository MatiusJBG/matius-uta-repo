@extends('layouts.app')
@section('title', 'Nuevo Cliente')

@section('content')
<!-- Contenido falso de fondo para dar la ilusión de Modal Contextual sobre el Index -->
<div class="sm:flex sm:items-center sm:justify-between mb-8 opacity-40 blur-sm pointer-events-none select-none">
    <div>
        <h2 class="text-base font-semibold leading-6 text-slate-900 flex items-center">
            <i data-lucide="users" class="w-5 h-5 mr-2 text-indigo-500"></i>
            Listado de Clientes
        </h2>
        <p class="mt-2 text-sm text-slate-600">Administración del directorio de clientes y sus datos de facturación.</p>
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
                    <i data-lucide="user-plus" class="h-5 w-5 text-indigo-600" aria-hidden="true"></i>
                </div>
                <h3 class="text-lg font-semibold leading-6 text-slate-900" id="modal-title">Registrar Nuevo Cliente</h3>
            </div>
            <button type="button" onclick="window.location='{{ route('customers.index') }}'" class="text-slate-400 hover:text-slate-500 transition-colors">
                <i data-lucide="x" class="h-6 w-6"></i>
            </button>
        </div>

        <form method="POST" action="{{ route('customers.store') }}" @submit="isSubmitting = true; hasErrors = false;">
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
                        <label for="documentNumber" class="block text-sm font-medium leading-6 text-slate-900">Número de Documento</label>
                        <div class="relative mt-2 rounded-md shadow-sm">
                            <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                                <i data-lucide="id-card" class="h-4 w-4 text-slate-400"></i>
                            </div>
                            <input type="text" name="documentNumber" id="documentNumber" value="{{ old('documentNumber') }}" maxlength="10" required placeholder="Ej: 1790000000 o 9999999999"
                                   class="block w-full rounded-md border-0 py-2.5 pl-10 text-slate-900 ring-1 ring-inset {{ $errors->has('documentNumber') ? 'ring-red-300 focus:ring-red-500' : 'ring-slate-300 focus:ring-indigo-600' }} placeholder:text-slate-400 focus:ring-2 focus:ring-inset sm:text-sm sm:leading-6 transition-all">
                        </div>
                        @error('documentNumber') <p class="mt-1 text-xs text-red-500">{{ $message }}</p> @enderror
                    </div>

                    <div class="sm:col-span-6">
                        <label for="firstName" class="block text-sm font-medium leading-6 text-slate-900">Nombres</label>
                        <div class="relative mt-2 rounded-md shadow-sm">
                            <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                                <i data-lucide="user" class="h-4 w-4 text-slate-400"></i>
                            </div>
                            <input type="text" name="firstName" id="firstName" value="{{ old('firstName') }}" maxlength="100" required placeholder="Juan"
                                   class="block w-full rounded-md border-0 py-2.5 pl-10 text-slate-900 ring-1 ring-inset {{ $errors->has('firstName') ? 'ring-red-300 focus:ring-red-500' : 'ring-slate-300 focus:ring-indigo-600' }} placeholder:text-slate-400 focus:ring-2 focus:ring-inset sm:text-sm sm:leading-6 transition-all">
                        </div>
                    </div>

                    <div class="sm:col-span-6">
                        <label for="lastName" class="block text-sm font-medium leading-6 text-slate-900">Apellidos</label>
                        <div class="relative mt-2 rounded-md shadow-sm">
                            <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                                <i data-lucide="users" class="h-4 w-4 text-slate-400"></i>
                            </div>
                            <input type="text" name="lastName" id="lastName" value="{{ old('lastName') }}" maxlength="100" required placeholder="Pérez"
                                   class="block w-full rounded-md border-0 py-2.5 pl-10 text-slate-900 ring-1 ring-inset {{ $errors->has('lastName') ? 'ring-red-300 focus:ring-red-500' : 'ring-slate-300 focus:ring-indigo-600' }} placeholder:text-slate-400 focus:ring-2 focus:ring-inset sm:text-sm sm:leading-6 transition-all">
                        </div>
                    </div>

                    <div class="sm:col-span-6">
                        <label for="phone" class="block text-sm font-medium leading-6 text-slate-900">Teléfono <span class="text-slate-400 font-normal">(Opcional)</span></label>
                        <div class="relative mt-2 rounded-md shadow-sm">
                            <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                                <i data-lucide="phone" class="h-4 w-4 text-slate-400"></i>
                            </div>
                            <input type="text" name="phone" id="phone" value="{{ old('phone') }}" maxlength="10" placeholder="0999999999"
                                   class="block w-full rounded-md border-0 py-2.5 pl-10 text-slate-900 ring-1 ring-inset ring-slate-300 placeholder:text-slate-400 focus:ring-2 focus:ring-inset focus:ring-indigo-600 sm:text-sm sm:leading-6 transition-all">
                        </div>
                    </div>

                    <div class="sm:col-span-6">
                        <label for="email" class="block text-sm font-medium leading-6 text-slate-900">Email <span class="text-slate-400 font-normal">(Opcional)</span></label>
                        <div class="relative mt-2 rounded-md shadow-sm">
                            <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                                <i data-lucide="mail" class="h-4 w-4 text-slate-400"></i>
                            </div>
                            <input type="email" name="email" id="email" value="{{ old('email') }}" maxlength="150" placeholder="juan@ejemplo.com"
                                   class="block w-full rounded-md border-0 py-2.5 pl-10 text-slate-900 ring-1 ring-inset ring-slate-300 placeholder:text-slate-400 focus:ring-2 focus:ring-inset focus:ring-indigo-600 sm:text-sm sm:leading-6 transition-all">
                        </div>
                    </div>

                    <div class="sm:col-span-8">
                        <label for="address" class="block text-sm font-medium leading-6 text-slate-900">Dirección <span class="text-slate-400 font-normal">(Opcional)</span></label>
                        <div class="relative mt-2 rounded-md shadow-sm">
                            <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                                <i data-lucide="map-pin" class="h-4 w-4 text-slate-400"></i>
                            </div>
                            <input type="text" name="address" id="address" value="{{ old('address') }}" maxlength="200" placeholder="Av. Principal y Secundaria"
                                   class="block w-full rounded-md border-0 py-2.5 pl-10 text-slate-900 ring-1 ring-inset ring-slate-300 placeholder:text-slate-400 focus:ring-2 focus:ring-inset focus:ring-indigo-600 sm:text-sm sm:leading-6 transition-all">
                        </div>
                    </div>

                    <div class="sm:col-span-4">
                        <label for="city" class="block text-sm font-medium leading-6 text-slate-900">Ciudad <span class="text-slate-400 font-normal">(Opcional)</span></label>
                        <div class="relative mt-2 rounded-md shadow-sm">
                            <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                                <i data-lucide="building-2" class="h-4 w-4 text-slate-400"></i>
                            </div>
                            <input type="text" name="city" id="city" value="{{ old('city') }}" maxlength="100" placeholder="Quito"
                                   class="block w-full rounded-md border-0 py-2.5 pl-10 text-slate-900 ring-1 ring-inset ring-slate-300 placeholder:text-slate-400 focus:ring-2 focus:ring-inset focus:ring-indigo-600 sm:text-sm sm:leading-6 transition-all">
                        </div>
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
                    <span x-text="isSubmitting ? 'Guardando...' : 'Guardar Cliente'"></span>
                </button>
                <button type="button" onclick="window.location='{{ route('customers.index') }}'"
                        class="mt-3 inline-flex w-full justify-center rounded-xl bg-white px-6 py-2.5 text-sm font-semibold text-slate-900 shadow-sm ring-1 ring-inset ring-slate-300 hover:bg-slate-50 sm:mt-0 sm:w-auto transition-all">
                    Cancelar
                </button>
            </div>
        </form>
    </div>
</div>
@endsection
