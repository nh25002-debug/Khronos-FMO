import { EstudianteComponent } from './estudiante/estudiante.component';
import { EncargadoComponent } from './encargado/encargado.component';
import { authGuard } from './auth.guard';
// importacion de tipos de enrutamiento de angular
import { Routes } from '@angular/router';
// importacion del componente de inicio de sesion
import { LoginComponent } from './login/login.component';
// importacion del componente de docentes
import { DocentesComponent } from './docentes/docentes.component';
// importacion del componente de administrador
import { AdministradorComponent } from './administrador/administrador.component';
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
        component: LoginComponent
    },
    // ruta para el panel de docentes
    {
        path: 'docentes',
        component: DocentesComponent, canActivate: [authGuard], data: {rol: 'Docente'}
    },
    // ruta para el panel de administrador
    {
        path: 'administrador',
        component: AdministradorComponent, canActivate: [authGuard], data: {rol: 'Administrador'}
    },
    { path: 'encargado', component: EncargadoComponent, canActivate: [authGuard], data: {rol: 'Encargado'} },
    { path: 'estudiante', component: EstudianteComponent, canActivate: [authGuard], data: {rol: 'Estudiante'} },
    // redireccion por defecto para rutas no encontradas
    {
        path: '**',
        redirectTo: 'login'
    }
];