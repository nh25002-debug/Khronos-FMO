import { Component, inject, ChangeDetectorRef } from '@angular/core';

import { Router } from '@angular/router';
import { ApiService, Sesion } from '../api.service';
@Component({
    selector: 'app-login',
    standalone: true,
    imports: [],
    templateUrl: './login.component.html',
    styleUrl: './login.component.css'
})
export class LoginComponent {
 private api=inject(ApiService); private router=inject(Router); private cdr=inject(ChangeDetectorRef);
 mensaje=''; ocupado=false;
 async entrar(event: Event) { event.preventDefault(); if(this.ocupado)return; const f=new FormData(event.target as HTMLFormElement); this.ocupado=true; this.mensaje=''; try {const u=await this.api.post<Sesion>('auth/login',{carnet:String(f.get('carnet')).trim(),contrasena:f.get('contrasena')}); await this.router.navigate([u.rol==='Administrador'?'/administrador':u.rol==='Encargado'?'/encargado':u.rol==='Estudiante'?'/estudiante':'/docentes']);} catch(e){this.mensaje=this.api.error(e);} finally{this.ocupado=false;this.cdr.markForCheck();} }


} 