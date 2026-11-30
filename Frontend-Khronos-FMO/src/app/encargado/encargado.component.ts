import { Component, inject, OnInit, OnDestroy, ViewChild, ElementRef, ChangeDetectorRef } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Calendar } from '@fullcalendar/core';
import timeGridPlugin from '@fullcalendar/timegrid';
import esLocale from '@fullcalendar/core/locales/es';
import { ApiService } from '../api.service';
import { construirOcupacion, coloresOcupacion, fechaLocal, TipoOcupacion } from './ocupacion-calendario';

type Vista = 'inicio'|'solicitudes'|'laboratorios'|'calendario'|'disponibilidad'|'bloqueos'|'mantenimiento'|'recursos'|'reportes'|'historial'|'horarios'|'uso';
interface Panel {
 espacios:any[]; disponibilidad:any[]; bloqueos:any[]; recursos:any[]; catalogo:any[]; reportes:any[]; historial:any[]; horarios:any[];
}
@Component({selector:'app-encargado',standalone:true,imports:[FormsModule],templateUrl:'./encargado.component.html',styleUrl:'./encargado.component.css'})
export class EncargadoComponent implements OnInit, OnDestroy {
 private api=inject(ApiService); private cdr=inject(ChangeDetectorRef);
 menu:{id:Vista;titulo:string;icono:string}[]=[
 {id:'inicio',titulo:'Inicio',icono:'hogar.png'}, {id:'solicitudes',titulo:'Solicitudes',icono:'sugerencia.png'},
 {id:'laboratorios',titulo:'Mis espacios académicos',icono:'dispositivos.png'}, {id:'calendario',titulo:'Calendario',icono:'dias-del-calendario.png'},
 {id:'uso',titulo:'Reporte por período',icono:'reporte.png'}, {id:'horarios',titulo:'Horarios ordinarios',icono:'dias-del-calendario.png'}, {id:'disponibilidad',titulo:'Disponibilidad',icono:'reloj-tres.png'}, {id:'bloqueos',titulo:'Bloqueos temporales',icono:'calendario-reloj.png'},
 {id:'mantenimiento',titulo:'Mantenimiento',icono:'laboratorios.png'}, {id:'recursos',titulo:'Recursos',icono:'computadora (1).png'},
 {id:'reportes',titulo:'Incidencias',icono:'reporte.png'}, {id:'historial',titulo:'Historial de reservas',icono:'reloj-historial.png'}];
 vista:Vista='inicio'; datos:Panel={espacios:[],disponibilidad:[],bloqueos:[],recursos:[],catalogo:[],reportes:[],historial:[],horarios:[]}; solicitudes:any[]=[];
 error=''; mensaje=''; ocupado=false; filtro='todas'; espacio=0; fecha='';
 disponibilidad={id:0,idEspacio:0,horario:'',estado:'Disponible'};
 recurso={idEspacio:0,idRecurso:0,cantidad:1};
 bloqueo={idEspacio:0,fecha:'',horaInicio:'07:00',horaFin:'08:00',motivo:''};
 desdeUso='';hastaUso='';uso:any[]=[];async consultarUso(){if(!this.desdeUso||!this.hastaUso||this.desdeUso>this.hastaUso){this.error='Seleccione un período válido.';return;}try{this.uso=await this.api.get<any[]>('encargado/uso?desde='+this.desdeUso+'&hasta='+this.hastaUso);this.error='';}catch(e){this.error=this.api.error(e);}finally{this.cdr.markForCheck();}}
 gruposHorario:any[]=[]; diasHorario=['Lunes','Martes','Miercoles','Jueves','Viernes','Sabado'];
 horario=this.nuevoHorario(); nuevoHorario(){return {idHorario:0,idEspacio:0,idGrupo:0,diaSemana:'Lunes',horaInicio:'07:00',horaFinalizacion:'08:00',fechaInicioVigencia:'',fechaFinVigencia:''};}
 editarHorario(h:any){this.horario={...h,horaInicio:h.horaInicio.slice(0,5),horaFinalizacion:h.horaFinalizacion.slice(0,5)};}
 async guardarHorario(){const {idHorario,...h}=this.horario;if(!h.idEspacio||!h.idGrupo||!h.fechaInicioVigencia||!h.fechaFinVigencia||h.fechaFinVigencia<h.fechaInicioVigencia||h.horaInicio>=h.horaFinalizacion){this.error='Revise espacio, grupo, fechas y horas.';return;}const body={...h,horaInicio:h.horaInicio.slice(0,5)+':00',horaFinalizacion:h.horaFinalizacion.slice(0,5)+':00'};await this.ejecutar(async()=>{if(idHorario)await this.api.put('horarios/'+idHorario,body);else await this.api.post('horarios',body);this.horario=this.nuevoHorario();},'Horario guardado.');}
 async quitarHorario(id:number){if(confirm('¿Eliminar horario ordinario?'))await this.ejecutar(()=>this.api.delete('horarios/'+id),'Horario eliminado.');}
 private calendario:Calendar|null=null;
 private inicioVisible=''; private finVisible='';
 tipoOcupacion:TipoOcupacion|'todos'='todos';
 readonly coloresOcupacion=coloresOcupacion;
 private ocupacion(inicio:string,fin:string){return construirOcupacion(this.datos,this.solicitudes,inicio,fin,this.espacio).filter(e=>this.tipoOcupacion==='todos'||e.tipo===this.tipoOcupacion);}

 @ViewChild('contenedorCalendario') set contenedorCalendario(ref:ElementRef<HTMLElement>|undefined){
  this.calendario?.destroy();this.calendario=null;
  if(!ref)return;
  this.calendario=new Calendar(ref.nativeElement,{
   plugins:[timeGridPlugin],initialView:'timeGridWeek',locale:esLocale,firstDay:1,timeZone:'local',
   slotMinTime:'06:00:00',slotMaxTime:'22:00:00',scrollTime:'06:00:00',height:680,
   editable:false,selectable:false,displayEventEnd:true,slotEventOverlap:false,
   headerToolbar:{left:'title',center:'',right:'prev,next today'},eventTimeFormat:{hour:'2-digit',minute:'2-digit',hour12:false},
   datesSet:info=>{this.inicioVisible=fechaLocal(info.start);this.finVisible=fechaLocal(info.end);this.cdr.markForCheck();},
   events:(info,success)=>success(this.ocupacion(fechaLocal(info.start),fechaLocal(info.end)).map(e=>({
    id:e.id,title:`${e.etiqueta} · ${e.espacio}${e.detalle?' · '+e.detalle:''}`,start:e.fecha+'T'+e.horaInicio,end:e.fecha+'T'+e.horaFin,
    backgroundColor:coloresOcupacion[e.tipo],borderColor:coloresOcupacion[e.tipo],textColor:'#fff'
   }))),
   eventDidMount:info=>{info.el.title=info.event.title;},
   eventClick:info=>{alert(info.event.title);}
  });
  this.calendario.render();
 }
 ngOnDestroy(){this.calendario?.destroy();}
 actualizarCalendario(){this.calendario?.refetchEvents();}
 irAFecha(){if(this.fecha)this.calendario?.gotoDate(this.fecha);}
 get titulo(){return this.menu.find(x=>x.id===this.vista)?.titulo??'Inicio';}
 get pendientes(){return this.solicitudes.filter(x=>x.estado==='pendiente').length;}
 get aprobadas(){return this.solicitudes.filter(x=>x.estado==='aprobada').length;}
 get filtradas(){return this.solicitudes.filter(x=>(this.filtro==='todas'||x.estado===this.filtro)&&(!this.espacio||x.idEspacio===this.espacio));}
 get eventos(){return this.ocupacion(this.inicioVisible,this.finVisible);}
 nombre(id:number){return this.datos.espacios.find(x=>x.idEspacio===id)?.nombreEspacio??('Espacio '+id);}
 etiqueta(estado:unknown){return String(estado??'Sin estado').replaceAll('_',' ');}
 ngOnInit(){void this.cargar();}
 cambiar(v:Vista){this.vista=v;this.error='';this.mensaje='';this.espacio=0;}
 private async leer(){const [datos,solicitudes,grupos]=await Promise.all([this.api.get<Panel>('encargado'),this.api.get<any[]>('solicitudes'),this.api.get<any[]>('horarios/grupos')]);this.gruposHorario=grupos;this.datos=datos;this.solicitudes=solicitudes;this.actualizarCalendario();}
 async cargar(){if(this.ocupado)return;this.ocupado=true;this.error='';try{await this.leer();}catch(e){this.error=this.api.error(e);}finally{this.ocupado=false;this.cdr.markForCheck();}}
 private async ejecutar(accion:()=>Promise<unknown>,mensaje:string){if(this.ocupado)return;this.ocupado=true;this.error='';this.mensaje='';try{await accion();this.mensaje=mensaje;try{await this.leer();}catch(e){this.error='Cambio guardado; no se pudo actualizar la vista: '+this.api.error(e);}}catch(e){this.error=this.api.error(e);}finally{this.ocupado=false;this.cdr.markForCheck();}}
 async decidir(id:number,estado:'APROBADA'|'RECHAZADA'){
 if(this.ocupado)return;let motivo:string|null=null;if(estado==='RECHAZADA'){motivo=prompt('Motivo del rechazo:');if(!motivo?.trim())return;}else if(!confirm('¿Aprobar esta reserva?'))return;
 await this.ejecutar(()=>this.api.put('solicitudes/'+id+'/decision',{estado,motivoRechazo:motivo}),'Solicitud actualizada.');}
 editarDisponibilidad(d:any){this.disponibilidad={id:d.idDisponibilidad,idEspacio:d.idEspacio,horario:d.horario??'',estado:d.estado};}
 limpiarDisponibilidad(){this.disponibilidad={id:0,idEspacio:0,horario:'',estado:'Disponible'};}
 async guardarDisponibilidad(){const {id,...d}=this.disponibilidad;if(!d.idEspacio||!d.horario.trim())return;await this.ejecutar(async()=>{if(id)await this.api.put('encargado/disponibilidad/'+id,d);else await this.api.post('encargado/disponibilidad',d);this.limpiarDisponibilidad();},'Disponibilidad guardada.');}
 async guardarRecurso() {
  const d = { ...this.recurso };

  if (!d.idEspacio || !d.idRecurso ||
      !Number.isInteger(d.cantidad) || d.cantidad < 1) {
    return;
  }

  await this.ejecutar(async () => {
    await this.api.post('encargado/recursos', d);

    this.recurso = {
      idEspacio: 0,
      idRecurso: 0,
      cantidad: 1
    };

  }, 'Cantidad del recurso guardada.');
}
 editarRecurso(r:any){this.recurso={idEspacio:r.idEspacio,idRecurso:r.idRecurso,cantidad:r.cantidad??1};}
 async guardarBloqueo(){const d={...this.bloqueo};if(!d.idEspacio||!d.fecha||!d.horaInicio||!d.horaFin||!d.motivo.trim())return;if(d.horaInicio>=d.horaFin){this.error='La hora final debe ser posterior a la inicial.';return;}await this.ejecutar(async()=>{await this.api.post('encargado/bloqueos',{...d,horaInicio:d.horaInicio.length===5?d.horaInicio+':00':d.horaInicio,horaFin:d.horaFin.length===5?d.horaFin+':00':d.horaFin});this.bloqueo={idEspacio:0,fecha:'',horaInicio:'07:00',horaFin:'08:00',motivo:''};},'Bloqueo registrado.');}
 async quitar(tipo:'bloqueos'|'recursos'|'disponibilidad',espacio:number,id:number){if(!confirm('¿Eliminar este registro?'))return;await this.ejecutar(()=>this.api.delete(`encargado/${tipo}/${espacio}/${id}`),'Registro eliminado.');}
 async mantenimiento(e:any){const finalizar=e.estado==='En_mantenimiento';const motivo=prompt(finalizar?'Motivo de finalización del mantenimiento:':'Motivo del mantenimiento:');if(!motivo?.trim())return;await this.ejecutar(()=>this.api.post(`encargado/mantenimiento/${e.idEspacio}${finalizar?'/finalizar':''}`,{motivo}),finalizar?'Mantenimiento finalizado.':'Espacio en mantenimiento.');}
 async resolver(r:any,estado:'EN_PROCESO'|'RESUELTA'){const resolucion=prompt(estado==='RESUELTA'?'Describe la solución:':'Observaciones de la atención:',r.resolucion??'');if(resolucion===null||(estado==='RESUELTA'&&!resolucion.trim()))return;await this.ejecutar(()=>this.api.put(`encargado/reportes/${r.idEspacio}/${r.idReporte}`,{estado,resolucion}),'Incidencia actualizada.');}
 async salir(){try{await this.api.salir();}catch(e){this.error=this.api.error(e);this.cdr.markForCheck();}}
}
