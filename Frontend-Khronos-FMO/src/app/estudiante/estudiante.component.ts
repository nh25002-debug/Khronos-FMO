import { Component, inject, ChangeDetectorRef, OnInit } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { ApiService } from '../api.service';
type Vista='inicio'|'solicitudes'|'reservas'|'horarios'|'espacios'|'notificaciones'|'calendario';
@Component({selector:'app-estudiante',standalone:true,imports:[FormsModule],templateUrl:'./estudiante.component.html',styleUrl:'./estudiante.component.css'})
export class EstudianteComponent implements OnInit {
 private api=inject(ApiService);private cdr=inject(ChangeDetectorRef);
 vista:Vista='inicio';datos:any={estudiante:{},puedeReservar:false,grupos:[],horarios:[],reservas:[],espacios:[],motivos:[]}; solicitudes:any[]=[];notificaciones:any[]=[];error='';mensaje='';ocupado=false;
 menu:{id:Vista;titulo:string;icono:string}[]=[{id:'inicio',titulo:'Inicio',icono:'hogar.png'},{id:'solicitudes',titulo:'Solicitar reserva',icono:'sugerencia.png'},{id:'reservas',titulo:'Mis reservas',icono:'reservas.png'},{id:'horarios',titulo:'Horarios y reservas de grupo',icono:'dias-del-calendario.png'},{id:'calendario',titulo:'Ocupación de espacios',icono:'dias-del-calendario.png'},{id:'espacios',titulo:'Espacios académicos',icono:'laboratorios.png'},{id:'notificaciones',titulo:'Notificaciones',icono:'reporte.png'}];
 fechaConsulta=''; eventosConsulta:any[]=[];async consultarOcupacion(){if(!this.fechaConsulta)return;try{this.eventosConsulta=await this.api.get<any[]>('consultas/calendario?desde='+this.fechaConsulta+'&hasta='+this.fechaConsulta);}catch(e){this.error=this.api.error(e);}finally{this.cdr.markForCheck();}} recursosDe(id:number){return this.recursosCatalogo.filter(r=>r.idEspacio===id);}
 recursosCatalogo:any[]=[]; get espaciosIndustriales(){return this.datos.espacios.filter((e:any)=>e.industrial);} get faltantes(){return this.formulario.recursosRequeridos.split(',').map(x=>x.trim()).filter(x=>x&&!this.recursosCatalogo.some(r=>r.idEspacio===this.formulario.idEspacio&&String(r.nombre).toLowerCase()===x.toLowerCase()));} formulario=this.nuevo();
 nuevo(){return {id:0,idGrupo:0,idEspacio:0,idMotivo:0,fecha:'',horaInicio:'07:00',horaFin:'08:00',tipoSolicitud:'Extraordinaria',justificacion:'',recursosRequeridos:''};}
 get titulo(){return this.menu.find(x=>x.id===this.vista)?.titulo??'Inicio';}
 get noLeidas(){return this.notificaciones.filter(n=>!n.fechaLectura).length;}
 get pendientes(){return this.solicitudes.filter(s=>s.estado==='pendiente').length;}
 get aprobadas(){return this.solicitudes.filter(s=>s.estado==='aprobada').length;}
 grupo(id:number){return this.datos.grupos.find((g:any)=>g.idGrupo===id);}
 ngOnInit(){void this.cargar();}
 cambiar(v:Vista){this.vista=v;this.error='';this.mensaje='';void this.cargar();}
 private async leer(){const [d,s,n,rc]=await Promise.all([this.api.get('estudiante'),this.api.get<any[]>('solicitudes'),this.api.get<any[]>('notificaciones'),this.api.get<any[]>('consultas/recursos-espacio')]);this.recursosCatalogo=rc;this.datos=d;this.solicitudes=s;this.notificaciones=n;}
 async cargar(){if(this.ocupado)return;this.ocupado=true;try{await this.leer();}catch(e){this.error=this.api.error(e);}finally{this.ocupado=false;this.cdr.markForCheck();}}
 private async ejecutar(fn:()=>Promise<unknown>,msg:string){if(this.ocupado)return;this.ocupado=true;this.error='';this.mensaje='';try{await fn();this.mensaje=msg;try{await this.leer();}catch(e){this.error='Cambio guardado; no se pudo actualizar la vista: '+this.api.error(e);}}catch(e){this.error=this.api.error(e);}finally{this.ocupado=false;this.cdr.markForCheck();}}
 async guardar(){const d=this.formulario;const g=this.grupo(d.idGrupo);if(!g||!d.idEspacio||!d.idMotivo||!d.fecha||!d.justificacion.trim()||d.horaFin<=d.horaInicio){this.error='Complete los datos y verifique el horario.';return;}
 const body={idGrupo:d.idGrupo,idEspacio:d.idEspacio,idMotivo:d.idMotivo,fecha:d.fecha,horaInicio:d.horaInicio.slice(0,5)+':00',horaFin:d.horaFin.slice(0,5)+':00',codigoAsignatura:g.codigoAsignatura,tipoSolicitud:'Extraordinaria',recursosRequeridos:d.recursosRequeridos,justificacion:d.justificacion.trim()};
 await this.ejecutar(async()=>{if(d.id)await this.api.put('estudiante/solicitudes/'+d.id,body);else await this.api.post('estudiante/solicitudes',body);this.formulario=this.nuevo();this.vista='reservas';},'Solicitud guardada.');}
 editar(s:any){this.formulario={id:s.id,idGrupo:s.idGrupo,idEspacio:s.idEspacio,idMotivo:s.idMotivo??0,fecha:s.fecha,horaInicio:s.horaInicio.slice(0,5),horaFin:s.horaFin.slice(0,5),tipoSolicitud:'Extraordinaria',justificacion:s.justificacion??'',recursosRequeridos:s.recursosRequeridos??''};this.vista='solicitudes';this.error='';this.mensaje='';}
 async verHistorial(id:number){try{const h=await this.api.get<any[]>('solicitudes/'+id+'/historial');alert(h.map(x=>`${x.fechaHora} · ${x.modificacion} · ${x.carnetUsuario}`).join('\n')||'Sin eventos');}catch(e){this.error=this.api.error(e);this.cdr.markForCheck();}}
 async cancelar(id:number){if(confirm('¿Cancelar esta reserva?'))await this.ejecutar(()=>this.api.put('solicitudes/'+id+'/cancelar',{}),'Reserva cancelada.');}
 async leerNotificacion(id:number){await this.ejecutar(()=>this.api.put('notificaciones/'+id+'/leer',{}),'Notificación marcada como leída.');}
 async salir(){try{await this.api.salir();}catch(e){this.error=this.api.error(e);this.cdr.markForCheck();}}
}
