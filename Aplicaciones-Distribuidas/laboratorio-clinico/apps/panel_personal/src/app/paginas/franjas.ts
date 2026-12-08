import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { Api, Avisos, ErrorApi, mensajeDe } from '../nucleo';

interface Franja { id_franja: number; inicio: string; fin: string; }
// Franjas de 30 minutos de 08:00 a 17:30
const HORAS = Array.from({ length: 20 }, (_, i) => `${String(8 + Math.floor(i / 2)).padStart(2, '0')}:${i % 2 ? '30' : '00'}`);

@Component({
  selector: 'app-franjas',
  imports: [FormsModule],
  template: `
    <div class="col" style="gap: 6px;"><span class="eyebrow">Administración</span><h1 class="d2">Franjas de atención</h1></div>

    <div class="rejilla">
      <div class="col" style="flex: 2 1 460px; min-width: 0; gap: 20px;">
        <div class="campo" style="max-width: 240px;"><label for="dia">Día</label>
          <input id="dia" name="dia" class="input sm" type="date" [ngModel]="dia()" (ngModelChange)="cambiar($event)"></div>
        <p class="small muted">Se muestran las franjas libres de ese día. Las que ya tienen una cita no aparecen y no se pueden desactivar.</p>
        @if (cargando()) { <p class="carga">Cargando…</p> }
        @else if (error()) { <p class="error" role="alert">{{ error() }}</p> }
        @else if (!lista().length) { <div class="vacio"><p class="d3">Sin franjas libres</p><p>Cree franjas para este día con el formulario.</p></div> }
        @else {
          <div class="caja-tabla">
            <table class="tabla">
              <thead><tr><th>Hora</th><th></th></tr></thead>
              <tbody>
                @for (f of lista(); track f.id_franja) {
                  <tr><td class="strong num">{{ f.inicio.slice(11, 16) }} a {{ f.fin.slice(11, 16) }}</td>
                    <td style="text-align: right;"><button class="btn ghost sm" type="button" (click)="desactivar(f)">Desactivar</button></td></tr>
                }
              </tbody>
            </table>
          </div>
        }
      </div>

      <form class="card col" style="flex: 1 1 320px; gap: 18px; padding: 28px;" (ngSubmit)="crear()">
        <h2 class="d3">Nueva franja</h2>
        <div class="campo"><label for="fd">Día</label><input id="fd" name="fd" class="input" type="date" [(ngModel)]="nuevaFecha"></div>
        <div class="campo"><label for="fh">Hora de inicio</label>
          <select id="fh" name="fh" class="select" [(ngModel)]="nuevaHora">@for (h of horas; track h) { <option [value]="h">{{ h }}</option> }</select></div>
        <p class="small muted">Cada franja dura 30 minutos y admite una sola cita.</p>
        @if (errorForm()) { <p class="error" role="alert">{{ errorForm() }}</p> }
        <button class="btn" type="submit" style="align-self: flex-start;" [disabled]="guardando()">Crear franja</button>
      </form>
    </div>
  `,
})
export class Franjas implements OnInit {
  private api = inject(Api);
  private avisos = inject(Avisos);
  horas = HORAS;
  dia = signal(new Date(Date.now() + 864e5).toISOString().slice(0, 10));
  lista = signal<Franja[]>([]);
  cargando = signal(true);
  error = signal<string | null>(null);
  guardando = signal(false);
  errorForm = signal<string | null>(null);
  nuevaFecha = this.dia();
  nuevaHora = '08:00';

  ngOnInit() { this.cargar(); }

  cambiar(d: string) { this.dia.set(d); this.cargar(); }

  async cargar() {
    this.cargando.set(true);
    try { this.lista.set(await this.api.esperar(this.api.get<Franja[]>(`/api/franjas?fecha=${this.dia()}`))); this.error.set(null); }
    catch (e) { this.lista.set([]); this.error.set(mensajeDe(e)); }
    this.cargando.set(false);
  }

  async crear() {
    this.guardando.set(true);
    this.errorForm.set(null);
    try {
      await this.api.esperar(this.api.post('/api/franjas', { inicio: `${this.nuevaFecha}T${this.nuevaHora}:00` }));
      this.avisos.mostrar('Franja creada.');
      this.dia.set(this.nuevaFecha);
      await this.cargar();
    } catch (e) {
      const campos = e instanceof ErrorApi && e.errores ? ' ' + Object.values(e.errores).join(' ') : '';
      this.errorForm.set(mensajeDe(e) + campos);
    }
    this.guardando.set(false);
  }

  async desactivar(f: Franja) {
    try { await this.api.esperar(this.api.post(`/api/franjas/${f.id_franja}/desactivar`)); this.avisos.mostrar('Franja desactivada.'); await this.cargar(); }
    catch (e) { this.avisos.mostrar(mensajeDe(e)); }
  }
}
