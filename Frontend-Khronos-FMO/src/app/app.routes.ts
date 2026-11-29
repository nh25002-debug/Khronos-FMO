import { authGuard } from './auth.guard';
// importacion de tipos de enrutamiento de angular
import { Routes } from '@angular/router';
// configuracion de las rutas principales de la aplicacion
export const routes: Routes = [
    // redireccion inicial hacia el inicio de sesion
    {
        path: '',
        redirectTo: 'login',
        pathMatch: 'full'
    },
    // ruta para la vista de inicio de sesion
    {
        path: 'login',
        loadComponent: () => import('./login/login.component').then(m => m.LoginComponent)
    },
    // ruta para el panel de docentes
    {
        path: 'docentes',
        loadComponent: () => import('./docentes/docentes.component').then(m => m.DocentesComponent),
        canActivate: [authGuard], data: {rol: 'Docente'}
    },
    // ruta para el panel de administrador
    {
        path: 'administrador',
        loadComponent: () => import('./administrador/administrador.component').then(m => m.AdministradorComponent),
        canActivate: [authGuard], data: {rol: 'Administrador'}
    },
    {
        path: 'encargado',
        loadComponent: () => import('./encargado/encargado.component').then(m => m.EncargadoComponent),
        canActivate: [authGuard], data: {rol: 'Encargado'}
    },
    {
        path: 'estudiante',
        loadComponent: () => import('./estudiante/estudiante.component').then(m => m.EstudianteComponent),
        canActivate: [authGuard], data: {rol: 'Estudiante'}
    },
    // redireccion por defecto para rutas no encontradas
    {
        path: '**',
        redirectTo: 'login'
    }
];