import { Routes } from '@angular/router';

import { exigir } from './nucleo';

export const routes: Routes = [
  { path: 'acceso', loadComponent: () => import('./paginas/acceso').then((m) => m.Acceso) },
  { path: 'laboratorio', canActivate: [exigir('LABORATORISTA')], loadComponent: () => import('./paginas/laboratorio').then((m) => m.Laboratorio) },
  { path: 'medico', canActivate: [exigir('MEDICO')], loadComponent: () => import('./paginas/medico').then((m) => m.Medico) },
  { path: 'admin', canActivate: [exigir('ADMINISTRADOR')], loadComponent: () => import('./paginas/resumen').then((m) => m.Resumen) },
  { path: 'admin/usuarios', canActivate: [exigir('ADMINISTRADOR')], loadComponent: () => import('./paginas/usuarios').then((m) => m.Usuarios) },
  { path: 'admin/examenes', canActivate: [exigir('ADMINISTRADOR')], loadComponent: () => import('./paginas/examenes').then((m) => m.Examenes) },
  { path: 'admin/franjas', canActivate: [exigir('ADMINISTRADOR')], loadComponent: () => import('./paginas/franjas').then((m) => m.Franjas) },
  { path: '', pathMatch: 'full', redirectTo: 'acceso' },
  { path: '**', redirectTo: 'acceso' },
];
