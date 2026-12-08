import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { Api, Avisos, mensajeDe } from '../nucleo';

interface Examen { id_detalle: number; codigo: string; examen: string; unidad: string | null; valor_referencia_min: number | null; valor_referencia_max: number | null; }
interface Solicitud { id_solicitud: number; codigo_solicitud: string; estado: string; inicio: string; paciente: string; examenes: Examen[]; }

@Component({
  selector: 'app-laboratorio',
  imports: [FormsModule],
  template: `
    <div class="fila entre" style="flex-wrap: wrap; gap: 16px;">
      <div class="col" style="gap: 6px;"><span class="eyebrow">Laboratorio</span><h1 class="d2">Solicitudes pendientes</h1></div>
      <span class="badge neutro">{{ lista().length }} por registrar</span>
    </div>

    <div class="rejilla">
      <div class="caja-tabla" style="flex: 1 1 380px; min-width: 0;">
        @if (cargando()) { <p class="carga">Cargando…</p> }
        @else if (errorLista()) { <p class="error" role="alert">{{ errorLista() }}</p> }
        @else if (!lista().length) { <div class="vacio"><p class="d3">Todo al día</p><p>No hay exámenes pendientes de resultado.</p></div> }
        @else {
          <table class="tabla">
            <thead><tr><th>Solicitud</th><th>Paciente</th><th>Exámenes</th></tr></thead>
            <tbody>
              @for (s of lista(); track s.id_solicitud) {
                <tr class="clic" [class.sel]="s.id_solicitud === elegida()?.id_solicitud" (click)="elegir(s)" tabindex="0" (keydown.enter)="elegir(s)">
                  <td class="strong num">{{ s.codigo_solicitud }}</td><td>{{ s.paciente }}</td><td class="num">{{ s.examenes.length }}</td>
                </tr>
              }
            </tbody>
          </table>
        }
      </div>

      @if (elegida(); as s) {
        <form class="card col fijo" style="flex: 1.3 1 460px; min-width: 0; gap: 24px; padding: 28px;" (ngSubmit)="guardar()">
          <div class="col" style="gap: 4px;"><span class="eyebrow">Registrar resultados</span><h2 class="d3 num">{{ s.codigo_solicitud }} · {{ s.paciente }}</h2></div>
          @for (e of s.examenes; track e.id_detalle) {
            <div class="fila" style="gap: 16px; flex-wrap: wrap; align-items: flex-end;">
              <div class="campo" style="flex: 1 1 200px;">
                <label [for]="'e' + e.id_detalle">{{ e.examen }}{{ e.unidad ? ' (' + e.unidad + ')' : '' }}</label>
                <input [id]="'e' + e.id_detalle" [name]="'e' + e.id_detalle" class="input num" [attr.inputmode]="esTexto(e) ? 'text' : 'decimal'" [(ngModel)]="valores[e.id_detalle]">
              </div>
              <div class="col" style="gap: 6px; padding-bottom: 10px; flex: 1 1 140px;">
                @switch (estado(e)) {
                  @case ('fuera') { <span class="badge alerta" style="align-self: flex-start;">Fuera de rango</span> }
                  @case ('dentro') { <span class="badge ok" style="align-self: flex-start;">Dentro de rango</span> }
                }
                <span class="small muted">{{ referencia(e) }}</span>
              </div>
            </div>
          }
          @if (error()) { <p class="error" role="alert">{{ error() }}</p> }
          <div class="fila" style="gap: 12px;">
            <button class="btn" type="submit" [disabled]="guardando()">{{ guardando() ? 'Guardando…' : 'Guardar resultados' }}</button>
            <button class="btn sec" type="button" (click)="cancelar()">Cancelar</button>
          </div>
        </form>
      }
    </div>
  `,
})
export class Laboratorio implements OnInit {
  private api = inject(Api);
  private avisos = inject(Avisos);
  lista = signal<Solicitud[]>([]);
  elegida = signal<Solicitud | null>(null);
  cargando = signal(true);
  guardando = signal(false);
  error = signal<string | null>(null);
  errorLista = signal<string | null>(null);
  valores: Record<number, string> = {};

  ngOnInit() { this.cargar(); }

  async cargar() {
    this.cargando.set(true);
    try {
      this.lista.set(await this.api.esperar(this.api.get<Solicitud[]>('/api/solicitudes/pendientes')));
      this.errorLista.set(null);
    } catch (e) { this.errorLista.set(mensajeDe(e)); }
    this.cargando.set(false);
  }

  elegir(s: Solicitud) { this.elegida.set(s); this.valores = {}; this.error.set(null); }
  cancelar() { this.elegida.set(null); this.valores = {}; }
  esTexto(e: Examen) { return e.valor_referencia_min === null && e.valor_referencia_max === null; }

  estado(e: Examen): 'fuera' | 'dentro' | '' {
    const v = parseFloat((this.valores[e.id_detalle] ?? '').replace(',', '.'));
    if (this.esTexto(e) || Number.isNaN(v)) return '';
    return (e.valor_referencia_min !== null && v < e.valor_referencia_min) || (e.valor_referencia_max !== null && v > e.valor_referencia_max) ? 'fuera' : 'dentro';
  }

  referencia(e: Examen) {
    const { valor_referencia_min: a, valor_referencia_max: b } = e;
    if (a === null && b === null) return 'Resultado descriptivo';
    return a !== null && b !== null ? `Referencia ${a} a ${b}` : a !== null ? `Referencia desde ${a}` : `Referencia hasta ${b}`;
  }

  async guardar() {
    const s = this.elegida();
    if (!s) return;
    const llenos = s.examenes.filter((e) => (this.valores[e.id_detalle] ?? '').trim() !== '');
    if (!llenos.length) { this.error.set('Escriba al menos un resultado.'); return; }
    for (const e of llenos) {
      if (!this.esTexto(e) && Number.isNaN(parseFloat(this.valores[e.id_detalle].replace(',', '.')))) {
        this.error.set(`El valor de ${e.examen} debe ser un número.`); return;
      }
    }
    this.guardando.set(true);
    this.error.set(null);
    let guardados = 0;
    try {
      for (const e of llenos) {
        const v = this.valores[e.id_detalle].trim();
        await this.api.esperar(this.api.post('/api/resultados', { id_detalle: e.id_detalle, ...(this.esTexto(e) ? { valor_texto: v } : { valor_numerico: parseFloat(v.replace(',', '.')) }) }));
        guardados++;
      }
      this.avisos.mostrar(`${guardados} resultado${guardados === 1 ? '' : 's'} guardado${guardados === 1 ? '' : 's'}.`);
      this.cancelar();
    } catch (e) {
      this.error.set(`${mensajeDe(e)}${guardados ? ` (se guardaron ${guardados} antes del error)` : ''}`);
    }
    this.guardando.set(false);
    await this.cargar();
  }
}
