// Nucleo: sesion, cliente de la API, interceptor y guardias de ruta.
import { HttpClient, HttpErrorResponse, HttpInterceptorFn } from '@angular/common/http';
import { Injectable, computed, inject, signal } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { Observable, catchError, firstValueFrom, throwError } from 'rxjs';

export type Rol = 'LABORATORISTA' | 'MEDICO' | 'ADMINISTRADOR';
export const ROLES_DEL_PANEL: Rol[] = ['LABORATORISTA', 'MEDICO', 'ADMINISTRADOR'];

export interface Usuario { id_usuario: number; correo: string; rol: string; permisos: string[]; nombre?: string | null; }

export class ErrorApi {
  constructor(public estado: number, public mensaje: string, public errores?: Record<string, string>) {}
}

/** Mensaje legible de cualquier error. */
export function mensajeDe(e: unknown): string {
  return e instanceof ErrorApi ? e.mensaje : 'Ocurrió un error inesperado.';
}

@Injectable({ providedIn: 'root' })
export class Sesion {
  readonly token = signal<string | null>(null);
  readonly usuario = signal<Usuario | null>(null);
  readonly activa = computed(() => this.token() !== null);

  constructor() {
    const t = localStorage.getItem('panel_token');
    if (t && !this.vencido(t)) {
      this.token.set(t);
      this.usuario.set(JSON.parse(localStorage.getItem('panel_usuario') ?? 'null'));
    } else {
      localStorage.removeItem('panel_token');
      localStorage.removeItem('panel_usuario');
    }
  }

  iniciar(token: string, usuario: Usuario) {
    this.token.set(token);
    this.usuario.set(usuario);
    localStorage.setItem('panel_token', token);
    localStorage.setItem('panel_usuario', JSON.stringify(usuario));
  }

  cerrar() {
    this.token.set(null);
    this.usuario.set(null);
    localStorage.removeItem('panel_token');
    localStorage.removeItem('panel_usuario');
  }

  private vencido(t: string): boolean {
    try {
      const carga = JSON.parse(atob(t.split('.')[1].replace(/-/g, '+').replace(/_/g, '/')));
      return carga.exp * 1000 < Date.now();
    } catch {
      return true;
    }
  }
}

/** Agrega el token a cada peticion y cierra la sesion si el servidor responde 401. */
export const interceptorAuth: HttpInterceptorFn = (req, next) => {
  const sesion = inject(Sesion);
  const router = inject(Router);
  const t = sesion.token();
  const conToken = t ? req.clone({ setHeaders: { Authorization: `Bearer ${t}` } }) : req;
  return next(conToken).pipe(
    catchError((e: HttpErrorResponse) => {
      if (e.status === 401 && t && !req.url.includes('/api/auth/login')) {
        sesion.cerrar();
        router.navigateByUrl('/acceso');
        return throwError(() => new ErrorApi(401, 'Su sesión expiró. Inicie sesión nuevamente.'));
      }
      return throwError(() => traducir(e));
    }),
  );
};

function traducir(e: HttpErrorResponse): ErrorApi {
  if (e.status === 0) return new ErrorApi(0, 'No hay conexión con el servidor. Intente de nuevo en unos segundos.');
  const cuerpo = e.error;
  if (cuerpo && typeof cuerpo === 'object' && 'mensaje' in cuerpo) {
    return new ErrorApi(e.status, cuerpo.mensaje as string, cuerpo.errores as Record<string, string> | undefined);
  }
  return new ErrorApi(e.status, 'No se pudo completar la operación.');
}

@Injectable({ providedIn: 'root' })
export class Api {
  private http = inject(HttpClient);
  get = <T>(ruta: string) => this.http.get<T>(ruta);
  post = <T>(ruta: string, cuerpo?: unknown) => this.http.post<T>(ruta, cuerpo ?? {});
  put = <T>(ruta: string, cuerpo?: unknown) => this.http.put<T>(ruta, cuerpo ?? {});
  pdf = (ruta: string): Observable<Blob> => this.http.get(ruta, { responseType: 'blob' });
  esperar = <T>(o: Observable<T>) => firstValueFrom(o);

  /** Descarga un PDF pedido con el token (no se puede usar un enlace simple). */
  async descargar(ruta: string, nombre: string) {
    const blob = await firstValueFrom(this.pdf(ruta));
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = nombre;
    a.click();
    URL.revokeObjectURL(url);
  }
}

export const rutaInicial = (rol: string | undefined): string =>
  rol === 'LABORATORISTA' ? '/laboratorio' : rol === 'MEDICO' ? '/medico' : rol === 'ADMINISTRADOR' ? '/admin' : '/acceso';

/** Exige sesion y, opcionalmente, un rol. */
export const exigir = (...roles: Rol[]): CanActivateFn => () => {
  const sesion = inject(Sesion);
  const router = inject(Router);
  if (!sesion.activa()) return router.parseUrl('/acceso');
  const rol = sesion.usuario()?.rol as Rol | undefined;
  if (roles.length && (!rol || !roles.includes(rol))) return router.parseUrl(rutaInicial(rol));
  return true;
};

/** Aviso breve (toast) compartido. */
@Injectable({ providedIn: 'root' })
export class Avisos {
  readonly texto = signal<string | null>(null);
  private temporizador?: ReturnType<typeof setTimeout>;
  mostrar(t: string) {
    this.texto.set(t);
    clearTimeout(this.temporizador);
    this.temporizador = setTimeout(() => this.texto.set(null), 3500);
  }
}
