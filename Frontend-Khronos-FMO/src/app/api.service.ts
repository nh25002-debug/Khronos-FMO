import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpErrorResponse } from '@angular/common/http';
import { firstValueFrom } from 'rxjs';
import { Router } from '@angular/router';
export interface Sesion { carnet: string; nombre: string; rol: string; }
@Injectable({providedIn: 'root'})
export class ApiService {
 private http = inject(HttpClient);
 private router = inject(Router);
 get<T = any>(ruta: string): Promise<T> { return firstValueFrom(this.http.get<T>('/api/'+ruta, {withCredentials:true})); }
 post<T = any>(ruta: string, datos: unknown): Promise<T> { return firstValueFrom(this.http.post<T>('/api/'+ruta,datos,{withCredentials:true})); }
 put(ruta: string, datos: unknown): Promise<unknown> { return firstValueFrom(this.http.put('/api/'+ruta,datos,{withCredentials:true})); }
 delete(ruta: string): Promise<unknown> { return firstValueFrom(this.http.delete('/api/'+ruta,{withCredentials:true})); }
 async salir(): Promise<void> { try { await this.post('auth/logout',{}); } catch(e) { if (!(e instanceof HttpErrorResponse && e.status===401)) throw e; } await this.router.navigate(['/login']); }
 error(e: unknown): string { if(e instanceof HttpErrorResponse) { if(e.status===401) return 'Credenciales incorrectas o sesión vencida.'; if(e.status===403) return 'No tienes permisos para esta operación.'; if(e.status===0) return 'No se pudo conectar con la API.'; return e.error?.mensaje || (typeof e.error==='string' ? e.error : e.error?.title) || `Error HTTP ${e.status}`; } return e instanceof Error?e.message:'Error inesperado'; }
}
