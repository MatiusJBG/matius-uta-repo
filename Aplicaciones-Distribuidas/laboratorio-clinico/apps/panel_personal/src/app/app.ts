import { Component, inject } from '@angular/core';
import { Router, RouterLink, RouterLinkActive, RouterOutlet } from '@angular/router';

import { Avisos, Sesion } from './nucleo';

/** Estructura comun: menu lateral segun el rol y contenido de cada pagina. */
@Component({
  selector: 'app-root',
  imports: [RouterOutlet, RouterLink, RouterLinkActive],
  template: `
    @if (sesion.activa()) {
      <div class="shell">
        <aside class="lateral">
          <span class="marca">Laboratorio <i>clínico</i></span>
          <nav class="menu" aria-label="Menú principal">
            @for (m of menu(); track m.ruta) {
              <a [routerLink]="m.ruta" routerLinkActive="on" [routerLinkActiveOptions]="{ exact: m.exacta }">{{ m.texto }}</a>
            }
          </nav>
          <div class="col" style="gap: 2px; margin-top: auto;">
            <span class="strong">{{ sesion.usuario()?.nombre || sesion.usuario()?.correo }}</span>
            <span class="small muted">{{ rolTexto() }}</span>
            <a class="small enlace" style="margin-top: 8px;" (click)="salir()" tabindex="0" (keydown.enter)="salir()" role="button">Cerrar sesión</a>
          </div>
        </aside>
        <main class="principal"><router-outlet /></main>
      </div>
    } @else {
      <router-outlet />
    }
    @if (avisos.texto(); as t) { <div class="aviso" role="status">{{ t }}</div> }
  `,
})
export class App {
  protected sesion = inject(Sesion);
  protected avisos = inject(Avisos);
  private router = inject(Router);

  protected menu() {
    switch (this.sesion.usuario()?.rol) {
      case 'LABORATORISTA': return [{ ruta: '/laboratorio', texto: 'Pendientes', exacta: true }];
      case 'MEDICO': return [{ ruta: '/medico', texto: 'Mis pacientes', exacta: true }];
      case 'ADMINISTRADOR': return [
        { ruta: '/admin', texto: 'Resumen', exacta: true }, { ruta: '/admin/usuarios', texto: 'Usuarios', exacta: true },
        { ruta: '/admin/examenes', texto: 'Exámenes', exacta: true }, { ruta: '/admin/franjas', texto: 'Franjas', exacta: true },
      ];
      default: return [];
    }
  }

  protected rolTexto() {
    return ({ LABORATORISTA: 'Laboratorista', MEDICO: 'Médico', ADMINISTRADOR: 'Administrador' } as Record<string, string>)[this.sesion.usuario()?.rol ?? ''] ?? '';
  }

  protected salir() {
    this.sesion.cerrar();
    this.router.navigateByUrl('/acceso');
  }
}
