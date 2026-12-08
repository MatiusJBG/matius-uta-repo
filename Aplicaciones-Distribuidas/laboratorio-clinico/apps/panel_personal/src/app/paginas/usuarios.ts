import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { Api, Avisos, ErrorApi, mensajeDe } from '../nucleo';

interface U { id_usuario: number; correo: string; rol: string; activo: boolean; nombre: string | null; }
const ROLES = [{ v: 'LABORATORISTA', t: 'Laboratorista' }, { v: 'MEDICO', t: 'Médico' }, { v: 'ADMINISTRADOR', t: 'Administrador' }, { v: 'SISTEMA_EXTERNO', t: 'Sistema externo' }];
const texto = (rol: string) => ({ ...Object.fromEntries(ROLES.map((r) => [r.v, r.t])), PACIENTE: 'Paciente' } as Record<string, string>)[rol] ?? rol;

@Component({
  selector: 'app-usuarios',
  imports: [FormsModule],
  template: `
    <div class="fila entre" style="flex-wrap: wrap; gap: 16px;">
      <div class="col" style="gap: 6px;"><span class="eyebrow">Administración</span><h1 class="d2">Usuarios</h1></div>
      <button class="btn sm" type="button" (click)="abrir()">Nuevo usuario</button>
    </div>

    <div class="rejilla">
      <div class="caja-tabla" style="flex: 2 1 460px; min-width: 0;">
        @if (error()) { <p class="error" role="alert">{{ error() }}</p> }
        @else if (cargando()) { <p class="carga">Cargando…</p> }
        @else {
          <table class="tabla">
            <thead><tr><th>Nombre</th><th>Rol</th><th>Estado</th><th></th></tr></thead>
            <tbody>
              @for (u of lista(); track u.id_usuario) {
                <tr>
                  <td><span class="strong">{{ u.nombre || '—' }}</span><br><span class="small muted">{{ u.correo }}</span></td>
                  <td>{{ rolTexto(u.rol) }}</td>
                  <td><span class="badge" [class.ok]="u.activo" [class.neutro]="!u.activo">{{ u.activo ? 'Activo' : 'Inactivo' }}</span></td>
                  <td style="text-align: right;"><button class="btn ghost sm" type="button" (click)="alternar(u)">{{ u.activo ? 'Desactivar' : 'Activar' }}</button></td>
                </tr>
              }
            </tbody>
          </table>
        }
      </div>

      @if (abierto()) {
        <form class="card col" style="flex: 1 1 320px; gap: 20px; padding: 28px;" (ngSubmit)="crear()">
          <div class="fila entre"><h2 class="d3">Nuevo usuario</h2><span class="small muted">Los pacientes se registran solos</span></div>
          <div class="campo"><label for="rol">Rol</label>
            <select id="rol" name="rol" class="select" [(ngModel)]="f.rol">@for (r of roles; track r.v) { <option [value]="r.v">{{ r.t }}</option> }</select></div>
          @if (f.rol === 'LABORATORISTA' || f.rol === 'MEDICO') {
            <div class="fila" style="gap: 12px;">
              <div class="campo" style="flex: 1;"><label for="nom">Nombres</label><input id="nom" name="nom" class="input" [(ngModel)]="f.nombres"></div>
              <div class="campo" style="flex: 1;"><label for="ape">Apellidos</label><input id="ape" name="ape" class="input" [(ngModel)]="f.apellidos"></div>
            </div>
          }
          @if (f.rol === 'MEDICO') {
            <div class="campo"><label for="esp">Especialidad</label><input id="esp" name="esp" class="input" [(ngModel)]="f.especialidad"></div>
            <div class="campo"><label for="reg">Registro profesional</label><input id="reg" name="reg" class="input" [(ngModel)]="f.registro_profesional"></div>
          }
          <div class="campo"><label for="cor">Correo electrónico</label><input id="cor" name="cor" class="input" type="email" [(ngModel)]="f.correo"></div>
          <div class="campo"><label for="pas">Contraseña temporal</label><input id="pas" name="pas" class="input" type="password" autocomplete="new-password" [(ngModel)]="f.password"></div>
          @if (errorForm()) { <p class="error" role="alert">{{ errorForm() }}</p> }
          <div class="fila" style="gap: 12px;">
            <button class="btn" type="submit" [disabled]="guardando()">Crear usuario</button>
            <button class="btn sec" type="button" (click)="abierto.set(false)">Cancelar</button>
          </div>
        </form>
      }
    </div>
  `,
})
export class Usuarios implements OnInit {
  private api = inject(Api);
  private avisos = inject(Avisos);
  roles = ROLES;
  rolTexto = texto;
  lista = signal<U[]>([]);
  cargando = signal(true);
  error = signal<string | null>(null);
  abierto = signal(false);
  guardando = signal(false);
  errorForm = signal<string | null>(null);
  f = this.vacio();

  private vacio() { return { rol: 'LABORATORISTA', nombres: '', apellidos: '', especialidad: '', registro_profesional: '', correo: '', password: '' }; }
  ngOnInit() { this.cargar(); }

  async cargar() {
    try { this.lista.set(await this.api.esperar(this.api.get<U[]>('/api/admin/usuarios'))); this.error.set(null); }
    catch (e) { this.error.set(mensajeDe(e)); }
    this.cargando.set(false);
  }

  abrir() { this.f = this.vacio(); this.errorForm.set(null); this.abierto.set(true); }

  async crear() {
    this.guardando.set(true);
    this.errorForm.set(null);
    const cuerpo: Record<string, string> = { rol: this.f.rol, correo: this.f.correo.trim(), password: this.f.password };
    if (this.f.rol === 'LABORATORISTA' || this.f.rol === 'MEDICO') { cuerpo['nombres'] = this.f.nombres; cuerpo['apellidos'] = this.f.apellidos; }
    if (this.f.rol === 'MEDICO') { cuerpo['especialidad'] = this.f.especialidad; cuerpo['registro_profesional'] = this.f.registro_profesional; }
    try {
      await this.api.esperar(this.api.post('/api/admin/usuarios', cuerpo));
      this.avisos.mostrar('Usuario creado.');
      this.abierto.set(false);
      await this.cargar();
    } catch (e) {
      const campos = e instanceof ErrorApi && e.errores ? ' ' + Object.values(e.errores).join(' ') : '';
      this.errorForm.set(mensajeDe(e) + campos);
    }
    this.guardando.set(false);
  }

  async alternar(u: U) {
    try {
      await this.api.esperar(this.api.put(`/api/admin/usuarios/${u.id_usuario}/activo`, { activo: !u.activo }));
      this.avisos.mostrar(u.activo ? 'Usuario desactivado.' : 'Usuario activado.');
      await this.cargar();
    } catch (e) { this.avisos.mostrar(mensajeDe(e)); }
  }
}
