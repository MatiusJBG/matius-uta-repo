import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { Api, Avisos, mensajeDe } from '../nucleo';

interface Fila { id_solicitud: number; codigo: string; estado: string; paciente: string; examenes: number; con_resultado: number; }
interface Resultado { examen: string; unidad: string | null; valor_referencia_min: number | null; valor_referencia_max: number | null; valor_numerico: number | null; valor_texto: string | null; fuera_de_rango: boolean | null; fecha_registro: string | null; }
interface Detalle { id_solicitud: number; codigo: string; estado: string; paciente: string; resultados: Resultado[]; observaciones: { texto: string; fecha: string }[]; tratamientos: { diagnostico: string; indicaciones: string; fecha_inicio: string; fecha_fin: string | null; estado: string }[]; }

@Component({
  selector: 'app-medico',
  imports: [FormsModule],
  template: `
    <div class="col" style="gap: 6px;"><span class="eyebrow">Consulta médica</span><h1 class="d2">Mis pacientes</h1></div>

    <div class="rejilla">
      <div class="caja-tabla" style="flex: 1 1 320px; min-width: 0;">
        @if (cargando()) { <p class="carga">Cargando…</p> }
        @else if (errorLista()) { <p class="error" role="alert">{{ errorLista() }}</p> }
        @else if (!lista().length) { <div class="vacio"><p class="d3">Aún no tiene pacientes</p><p>Aparecerán aquí cuando lo elijan al reservar.</p></div> }
        @else {
          <table class="tabla">
            <thead><tr><th>Paciente</th><th>Estado</th></tr></thead>
            <tbody>
              @for (s of lista(); track s.id_solicitud) {
                <tr class="clic" [class.sel]="s.id_solicitud === elegida()?.id_solicitud" (click)="elegir(s)" tabindex="0" (keydown.enter)="elegir(s)">
                  <td><span class="strong">{{ s.paciente }}</span><br><span class="small muted num">{{ s.codigo }}</span></td>
                  <td><span class="badge" [class.ok]="s.estado === 'REVISADA'" [class.neutro]="s.estado === 'PENDIENTE' || s.estado === 'EN_PROCESO'">{{ estadoTexto(s.estado) }}</span></td>
                </tr>
              }
            </tbody>
          </table>
        }
      </div>

      @if (elegida()) {
        <div class="col" style="flex: 2 1 520px; min-width: 0; gap: 24px;">
          @if (cargandoDetalle()) { <p class="carga">Cargando…</p> }
          @else if (detalle(); as d) {
            <div class="card col" style="gap: 20px; padding: 28px;">
              <div class="fila entre" style="flex-wrap: wrap; gap: 12px;">
                <h2 class="d3 num">{{ d.codigo }} · {{ d.paciente }}</h2>
                <button class="btn sec sm" type="button" (click)="pdf(d)">Descargar PDF</button>
              </div>
              <div class="caja-tabla">
                <table class="tabla">
                  <thead><tr><th>Examen</th><th>Resultado</th><th>Referencia</th><th>Estado</th></tr></thead>
                  <tbody>
                    @for (r of d.resultados; track r.examen) {
                      <tr>
                        <td class="strong">{{ r.examen }}</td>
                        <td class="num">{{ r.valor_numerico ?? r.valor_texto ?? '—' }} {{ r.valor_numerico !== null ? r.unidad : '' }}</td>
                        <td class="num muted">{{ referencia(r) }}</td>
                        <td>
                          @if (r.fecha_registro === null) { <span class="badge neutro">Pendiente</span> }
                          @else if (r.fuera_de_rango) { <span class="badge alerta">Fuera de rango</span> }
                          @else if (r.fuera_de_rango === false) { <span class="badge ok">Normal</span> }
                        </td>
                      </tr>
                    }
                  </tbody>
                </table>
              </div>
              @for (o of d.observaciones; track o.fecha) { <p class="small"><span class="muted num">{{ o.fecha.slice(0, 10) }}</span> · {{ o.texto }}</p> }
            </div>

            @if (puedeActuar(d)) {
              <div style="display: flex; flex-wrap: wrap; gap: 24px;">
                <form class="card col" style="flex: 1 1 260px; gap: 16px;" (ngSubmit)="observar(d)">
                  <span class="eyebrow">Observación</span>
                  <div class="campo"><label for="obs">Seguimiento</label><textarea id="obs" name="obs" class="area" [(ngModel)]="observacion"></textarea></div>
                  @if (errorObs()) { <p class="error" role="alert">{{ errorObs() }}</p> }
                  <button class="btn sm" type="submit" style="align-self: flex-start;" [disabled]="guardando()">Guardar observación</button>
                </form>
                <form class="card col" style="flex: 1 1 260px; gap: 16px;" (ngSubmit)="tratar(d)">
                  <span class="eyebrow">Tratamiento</span>
                  <div class="campo"><label for="dx">Diagnóstico</label><input id="dx" name="dx" class="input sm" [(ngModel)]="t.diagnostico"></div>
                  <div class="campo"><label for="ind">Indicaciones</label><input id="ind" name="ind" class="input sm" [(ngModel)]="t.indicaciones"></div>
                  <div class="fila" style="gap: 12px;">
                    <div class="campo" style="flex: 1;"><label for="fi">Desde</label><input id="fi" name="fi" class="input sm" type="date" [(ngModel)]="t.fecha_inicio"></div>
                    <div class="campo" style="flex: 1;"><label for="ff">Hasta (opcional)</label><input id="ff" name="ff" class="input sm" type="date" [(ngModel)]="t.fecha_fin"></div>
                  </div>
                  @if (errorTrat()) { <p class="error" role="alert">{{ errorTrat() }}</p> }
                  <button class="btn sm" type="submit" style="align-self: flex-start;" [disabled]="guardando()">Definir tratamiento</button>
                </form>
              </div>
            } @else {
              <p class="small muted">Podrá registrar observaciones y tratamientos cuando el laboratorio termine todos los resultados.</p>
            }

            @for (tr of d.tratamientos; track tr.diagnostico + tr.fecha_inicio) {
              <div class="card soft col" style="gap: 6px;">
                <span class="eyebrow">Tratamiento definido · {{ tr.estado }}</span>
                <span class="strong">{{ tr.diagnostico }}</span><span class="small muted">{{ tr.indicaciones }} · desde {{ tr.fecha_inicio }}{{ tr.fecha_fin ? ' hasta ' + tr.fecha_fin : '' }}</span>
              </div>
            }
          } @else if (errorDetalle()) { <p class="error" role="alert">{{ errorDetalle() }}</p> }
        </div>
      }
    </div>
  `,
})
export class Medico implements OnInit {
  private api = inject(Api);
  private avisos = inject(Avisos);
  lista = signal<Fila[]>([]);
  elegida = signal<Fila | null>(null);
  detalle = signal<Detalle | null>(null);
  cargando = signal(true);
  cargandoDetalle = signal(false);
  guardando = signal(false);
  errorLista = signal<string | null>(null);
  errorDetalle = signal<string | null>(null);
  errorObs = signal<string | null>(null);
  errorTrat = signal<string | null>(null);
  observacion = '';
  t = { diagnostico: '', indicaciones: '', fecha_inicio: new Date().toISOString().slice(0, 10), fecha_fin: '' };

  ngOnInit() { this.cargar(); }

  async cargar() {
    this.cargando.set(true);
    try { this.lista.set(await this.api.esperar(this.api.get<Fila[]>('/api/medico/solicitudes'))); this.errorLista.set(null); }
    catch (e) { this.errorLista.set(mensajeDe(e)); }
    this.cargando.set(false);
  }

  async elegir(s: Fila) {
    this.elegida.set(s);
    this.cargandoDetalle.set(true);
    this.detalle.set(null);
    this.errorDetalle.set(null);
    try { this.detalle.set(await this.api.esperar(this.api.get<Detalle>(`/api/solicitudes/${s.id_solicitud}/resultados`))); }
    catch (e) { this.errorDetalle.set(mensajeDe(e)); }
    this.cargandoDetalle.set(false);
  }

  estadoTexto(e: string) { return ({ PENDIENTE: 'En análisis', EN_PROCESO: 'En análisis', RESULTADOS_LISTOS: 'Por revisar', REVISADA: 'Revisada' } as Record<string, string>)[e] ?? e; }
  puedeActuar(d: Detalle) { return d.estado === 'RESULTADOS_LISTOS' || d.estado === 'REVISADA'; }

  referencia(r: Resultado) {
    const { valor_referencia_min: a, valor_referencia_max: b } = r;
    return a === null && b === null ? '' : a !== null && b !== null ? `${a} a ${b}` : a !== null ? `desde ${a}` : `hasta ${b}`;
  }

  async pdf(d: Detalle) {
    try { await this.api.descargar(`/api/solicitudes/${d.id_solicitud}/informe.pdf`, `informe-${d.codigo}.pdf`); }
    catch (e) { this.avisos.mostrar(mensajeDe(e)); }
  }

  async observar(d: Detalle) {
    if (!this.observacion.trim()) { this.errorObs.set('Escriba la observación.'); return; }
    this.guardando.set(true); this.errorObs.set(null);
    try {
      await this.api.esperar(this.api.post(`/api/solicitudes/${d.id_solicitud}/observaciones`, { texto: this.observacion.trim() }));
      this.observacion = ''; this.avisos.mostrar('Observación guardada.');
      await this.elegir(this.elegida()!); await this.cargar();
    } catch (e) { this.errorObs.set(mensajeDe(e)); }
    this.guardando.set(false);
  }

  async tratar(d: Detalle) {
    if (!this.t.diagnostico.trim() || !this.t.indicaciones.trim()) { this.errorTrat.set('Complete el diagnóstico y las indicaciones.'); return; }
    this.guardando.set(true); this.errorTrat.set(null);
    try {
      await this.api.esperar(this.api.post(`/api/solicitudes/${d.id_solicitud}/tratamientos`, { diagnostico: this.t.diagnostico.trim(), indicaciones: this.t.indicaciones.trim(), fecha_inicio: this.t.fecha_inicio, ...(this.t.fecha_fin ? { fecha_fin: this.t.fecha_fin } : {}) }));
      this.t.diagnostico = ''; this.t.indicaciones = ''; this.t.fecha_fin = ''; this.avisos.mostrar('Tratamiento definido.');
      await this.elegir(this.elegida()!); await this.cargar();
    } catch (e) { this.errorTrat.set(mensajeDe(e)); }
    this.guardando.set(false);
  }
}
