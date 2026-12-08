import { CurrencyPipe } from '@angular/common';
import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { Api, Avisos, ErrorApi, mensajeDe } from '../nucleo';

interface E { id_tipo_examen: number; codigo: string; nombre: string; descripcion: string | null; unidad: string | null; valor_referencia_min: number | null; valor_referencia_max: number | null; precio: number; activo: boolean; }

@Component({
  selector: 'app-examenes',
  imports: [FormsModule, CurrencyPipe],
  template: `
    <div class="fila entre" style="flex-wrap: wrap; gap: 16px;">
      <div class="col" style="gap: 6px;"><span class="eyebrow">Administración</span><h1 class="d2">Catálogo de exámenes</h1></div>
      <button class="btn sm" type="button" (click)="nuevo()">Nuevo examen</button>
    </div>

    <div class="rejilla">
      <div class="caja-tabla" style="flex: 2 1 460px; min-width: 0;">
        @if (error()) { <p class="error" role="alert">{{ error() }}</p> }
        @else if (cargando()) { <p class="carga">Cargando…</p> }
        @else {
          <table class="tabla">
            <thead><tr><th>Examen</th><th>Unidad</th><th>Referencia</th><th>Precio</th><th>Estado</th></tr></thead>
            <tbody>
              @for (e of lista(); track e.id_tipo_examen) {
                <tr class="clic" [class.sel]="e.id_tipo_examen === editando()" (click)="editar(e)" tabindex="0" (keydown.enter)="editar(e)">
                  <td><span class="strong">{{ e.nombre }}</span><br><span class="small muted num">{{ e.codigo }}</span></td>
                  <td>{{ e.unidad || '—' }}</td>
                  <td class="num muted">{{ referencia(e) }}</td>
                  <td class="num">{{ e.precio | currency: 'USD' }}</td>
                  <td><span class="badge" [class.ok]="e.activo" [class.neutro]="!e.activo">{{ e.activo ? 'Activo' : 'Inactivo' }}</span></td>
                </tr>
              }
            </tbody>
          </table>
        }
      </div>

      @if (abierto()) {
        <form class="card col" style="flex: 1 1 320px; gap: 18px; padding: 28px;" (ngSubmit)="guardar()">
          <h2 class="d3">{{ editando() ? 'Editar examen' : 'Nuevo examen' }}</h2>
          <div class="fila" style="gap: 12px;">
            <div class="campo" style="flex: 1;"><label for="cod">Código</label><input id="cod" name="cod" class="input" [(ngModel)]="f.codigo"></div>
            <div class="campo" style="flex: 1;"><label for="pre">Precio (USD)</label><input id="pre" name="pre" class="input num" type="number" step="0.01" min="0" [(ngModel)]="f.precio"></div>
          </div>
          <div class="campo"><label for="nom">Nombre</label><input id="nom" name="nom" class="input" [(ngModel)]="f.nombre"></div>
          <div class="campo"><label for="des">Descripción</label><input id="des" name="des" class="input" [(ngModel)]="f.descripcion"></div>
          <div class="campo"><label for="uni">Unidad (vacía si el resultado es texto)</label><input id="uni" name="uni" class="input" [(ngModel)]="f.unidad"></div>
          <div class="fila" style="gap: 12px;">
            <div class="campo" style="flex: 1;"><label for="min">Referencia mínima</label><input id="min" name="min" class="input num" type="number" step="any" [(ngModel)]="f.min"></div>
            <div class="campo" style="flex: 1;"><label for="max">Referencia máxima</label><input id="max" name="max" class="input num" type="number" step="any" [(ngModel)]="f.max"></div>
          </div>
          <label class="fila" style="gap: 10px; min-height: 44px;"><input type="checkbox" name="act" style="width: 20px; height: 20px; accent-color: var(--ink);" [(ngModel)]="f.activo"> <span>Disponible para reservar</span></label>
          <p class="small muted">Cambiar el precio no altera las reservas ya hechas.</p>
          @if (errorForm()) { <p class="error" role="alert">{{ errorForm() }}</p> }
          <div class="fila" style="gap: 12px;">
            <button class="btn" type="submit" [disabled]="guardando()">Guardar</button>
            <button class="btn sec" type="button" (click)="abierto.set(false)">Cancelar</button>
          </div>
        </form>
      }
    </div>
  `,
})
export class Examenes implements OnInit {
  private api = inject(Api);
  private avisos = inject(Avisos);
  lista = signal<E[]>([]);
  cargando = signal(true);
  error = signal<string | null>(null);
  abierto = signal(false);
  editando = signal<number | null>(null);
  guardando = signal(false);
  errorForm = signal<string | null>(null);
  f = this.vacio();

  private vacio() { return { codigo: '', nombre: '', descripcion: '', unidad: '', min: null as number | null, max: null as number | null, precio: 0, activo: true }; }
  ngOnInit() { this.cargar(); }

  referencia(e: E) {
    const a = e.valor_referencia_min, b = e.valor_referencia_max;
    return a === null && b === null ? '—' : a !== null && b !== null ? `${a} a ${b}` : a !== null ? `desde ${a}` : `hasta ${b}`;
  }

  async cargar() {
    try { this.lista.set(await this.api.esperar(this.api.get<E[]>('/api/admin/examenes'))); this.error.set(null); }
    catch (e) { this.error.set(mensajeDe(e)); }
    this.cargando.set(false);
  }

  nuevo() { this.f = this.vacio(); this.editando.set(null); this.errorForm.set(null); this.abierto.set(true); }

  editar(e: E) {
    this.f = { codigo: e.codigo, nombre: e.nombre, descripcion: e.descripcion ?? '', unidad: e.unidad ?? '', min: e.valor_referencia_min, max: e.valor_referencia_max, precio: e.precio, activo: e.activo };
    this.editando.set(e.id_tipo_examen); this.errorForm.set(null); this.abierto.set(true);
  }

  async guardar() {
    this.guardando.set(true);
    this.errorForm.set(null);
    const cuerpo = {
      codigo: this.f.codigo, nombre: this.f.nombre, descripcion: this.f.descripcion || null, unidad: this.f.unidad || null,
      valor_referencia_min: this.f.min, valor_referencia_max: this.f.max, precio: this.f.precio, activo: this.f.activo,
    };
    try {
      const id = this.editando();
      await this.api.esperar(id ? this.api.put(`/api/examenes/${id}`, cuerpo) : this.api.post('/api/examenes', cuerpo));
      this.avisos.mostrar('Examen guardado.');
      this.abierto.set(false);
      await this.cargar();
    } catch (e) {
      const campos = e instanceof ErrorApi && e.errores ? ' ' + Object.values(e.errores).join(' ') : '';
      this.errorForm.set(mensajeDe(e) + campos);
    }
    this.guardando.set(false);
  }
}
