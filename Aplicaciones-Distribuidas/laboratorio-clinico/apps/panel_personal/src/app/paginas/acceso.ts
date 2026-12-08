import { Component, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';

import { Api, ROLES_DEL_PANEL, Sesion, Usuario, mensajeDe, rutaInicial } from '../nucleo';

@Component({
  selector: 'app-acceso',
  imports: [FormsModule],
  template: `
    <div style="min-height: 100vh; display: flex; flex-wrap: wrap;">
      <div style="flex: 1 1 520px; padding: 64px; display: flex; flex-direction: column; justify-content: space-between; min-height: 520px;">
        <span class="marca">Laboratorio <i>clínico</i></span>
        <div class="col" style="gap: 16px; max-width: 520px;">
          <span class="eyebrow">Panel del personal</span>
          <h1 class="d1" style="font-size: 56px;">Un lugar para cada tarea.</h1>
          <p class="muted">Laboratorio, consulta médica y administración, con lo justo en pantalla.</p>
        </div>
        <span class="small muted">Acceso solo para personal autorizado.</span>
      </div>

      <div style="flex: 1 1 480px; background: var(--soft); display: flex; align-items: center; justify-content: center; padding: 48px 24px;">
        <form class="card col" style="width: 100%; max-width: 420px; gap: 24px; padding: 36px;" (ngSubmit)="entrar()">
          <h2 class="d2">Iniciar sesión</h2>
          <div class="campo"><label for="correo">Correo electrónico</label>
            <input id="correo" name="correo" class="input" type="email" autocomplete="username" [(ngModel)]="correo"></div>
          <div class="campo"><label for="clave">Contraseña</label>
            <input id="clave" name="clave" class="input" type="password" autocomplete="current-password" [(ngModel)]="clave"></div>
          @if (error()) { <p class="error" role="alert">{{ error() }}</p> }
          <button class="btn block" type="submit" [disabled]="cargando()">{{ cargando() ? 'Entrando…' : 'Entrar' }}</button>
        </form>
      </div>
    </div>
  `,
})
export class Acceso {
  private api = inject(Api);
  private sesion = inject(Sesion);
  private router = inject(Router);
  correo = '';
  clave = '';
  error = signal<string | null>(null);
  cargando = signal(false);

  async entrar() {
    if (!this.correo.trim() || !this.clave) { this.error.set('Escriba su correo y su contraseña.'); return; }
    this.cargando.set(true);
    this.error.set(null);
    try {
      const r = await this.api.esperar(this.api.post<{ token: string; usuario: Usuario }>('/api/auth/login', { correo: this.correo.trim(), password: this.clave }));
      if (!ROLES_DEL_PANEL.includes(r.usuario.rol as never)) {
        this.error.set('Esta cuenta no tiene acceso al panel del personal. Los pacientes usan el portal público.');
        return;
      }
      this.sesion.iniciar(r.token, r.usuario);
      try {
        const yo = await this.api.esperar(this.api.get<Usuario>('/api/auth/yo'));
        this.sesion.iniciar(r.token, { ...r.usuario, nombre: yo.nombre });
      } catch { /* el nombre es solo un saludo */ }
      await this.router.navigateByUrl(rutaInicial(r.usuario.rol));
    } catch (e) {
      this.error.set(mensajeDe(e));
    } finally {
      this.cargando.set(false);
    }
  }
}
