import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { ApiService, Sesion } from './api.service';
export const authGuard: CanActivateFn = async (route) => { const api=inject(ApiService), router=inject(Router); try {const u=await api.get<Sesion>('auth/me'); return u.rol===route.data['rol'] ? true : router.createUrlTree([u.rol==='Administrador'?'/administrador':u.rol==='Encargado'?'/encargado':u.rol==='Estudiante'?'/estudiante':'/docentes']);} catch {return router.createUrlTree(['/login']);} };
