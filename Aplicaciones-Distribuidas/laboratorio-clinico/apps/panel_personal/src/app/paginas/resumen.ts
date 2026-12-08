import { CurrencyPipe } from '@angular/common';
import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { Api, Avisos, mensajeDe } from '../nucleo';

interface Dia { dia: string; citas: number; canceladas: number; ingresos: number; aprobados: number; rechazados: number; }
interface Reporte { total_citas: number; total_canceladas: number; ingresos_aprobados: number; pagos_aprobados: number; pagos_rechazados: number; pagos_pendientes: number; dias: Dia[]; }

const iso = (d: Date) => d.toISOString().slice(0, 10);

@Component({
  selector: 'app-resumen',
  imports: [FormsModule, CurrencyPipe],
  template: `
    <div class="fila entre" style="flex-wrap: wrap; gap: 16px; align-items: flex-end;">
      <div class="col" style="gap: 6px;"><span class="eyebrow">Resumen administrativo</span><h1 class="d2">Citas e ingresos</h1></div>
      <form class="fila" style="gap: 12px; flex-wrap: wrap;" (ngSubmit)="cargar()">
        <div class="campo"><label for="d">Desde</label><input id="d" name="d" class="input sm" type="date" [(ngModel)]="desde"></div>
        <div class="campo"><label for="h">Hasta</label><input id="h" name="h" class="input sm" type="date" [(ngModel)]="hasta"></div>
        <button class="btn sec sm" type="submit" style="align-self: flex-end;">Actualizar</button>
        <button class="btn sm" type="button" style="align-self: flex-end;" (click)="pdf()">Descargar PDF</button>
      </form>
    </div>
    @if (error()) { <p class="error" role="alert">{{ error() }}</p> }

    @if (reporte(); as r) {
      <div style="display: flex; flex-wrap: wrap; gap: 16px;">
        <div class="kpi"><span class="eyebrow">Citas vigentes</span><b class="num">{{ r.total_citas }}</b></div>
        <div class="kpi"><span class="eyebrow">Ingresos aprobados</span><b class="num">{{ r.ingresos_aprobados | currency: 'USD' }}</b></div>
        <div class="kpi"><span class="eyebrow">Pagos aprobados</span><b class="num">{{ r.pagos_aprobados }}</b></div>
        <div class="kpi"><span class="eyebrow">Pagos rechazados</span><b class="num" [style.color]="r.pagos_rechazados ? 'var(--danger)' : ''">{{ r.pagos_rechazados }}</b></div>
      </div>
    }

    <div class="rejilla">
      <div class="caja-tabla" style="flex: 2 1 420px; min-width: 0;">
        @if (reporte(); as r) {
          @if (r.dias.length) {
            <table class="tabla">
              <thead><tr><th>Día</th><th>Citas</th><th>Canceladas</th><th>Ingresos</th><th>Rechazados</th></tr></thead>
              <tbody>
                @for (d of r.dias; track d.dia) {
                  <tr><td class="strong num">{{ d.dia }}</td><td class="num">{{ d.citas }}</td><td class="num muted">{{ d.canceladas }}</td><td class="num">{{ d.ingresos | currency: 'USD' }}</td><td class="num">{{ d.rechazados }}</td></tr>
                }
              </tbody>
            </table>
          } @else { <div class="vacio"><p class="d3">Sin movimiento</p><p>No hay citas en este periodo.</p></div> }
        } @else if (!error()) { <p class="carga">Cargando…</p> }
      </div>

    </div>
  `,
})
export class Resumen implements OnInit {
  private api = inject(Api);
  private avisos = inject(Avisos);
  desde = iso(new Date(Date.now() - 7 * 864e5));
  hasta = iso(new Date(Date.now() + 30 * 864e5));
  reporte = signal<Reporte | null>(null);
  error = signal<string | null>(null);

  ngOnInit() { this.cargar(); }

  async cargar() {
    this.error.set(null);
    try { this.reporte.set(await this.api.esperar(this.api.get<Reporte>(`/api/reportes/administrativo?desde=${this.desde}&hasta=${this.hasta}`))); }
    catch (e) { this.reporte.set(null); this.error.set(mensajeDe(e)); }
  }

  async pdf() {
    try { await this.api.descargar(`/api/reportes/administrativo.pdf?desde=${this.desde}&hasta=${this.hasta}`, `resumen-${this.desde}-${this.hasta}.pdf`); }
    catch (e) { this.avisos.mostrar(mensajeDe(e)); }
  }
}
