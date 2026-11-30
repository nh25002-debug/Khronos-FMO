// importacion del decorador principal de angular
import { Component, inject, ChangeDetectorRef, OnInit } from '@angular/core';
// importacion para la navegacion entre rutas

// definicion de las vistas permitidas en el panel
import { ApiService } from '../api.service';
type Vista = 'inicio' | 'solicitudes' | 'laboratorios' | 'usuarios' | 'reportes' | 'historial' | 'horarios';
// configuracion del componente de administrador
@Component({
  selector: 'app-administrador',
  standalone: true,
  imports: [],
  templateUrl: './administrador.component.html',
  styleUrl: './administrador.component.css'
})
// clase principal del componente de administrador
export class AdministradorComponent implements OnInit {
 private api=inject(ApiService); private cdr=inject(ChangeDetectorRef);
 error=''; ocupado=false; espacios: any[]=[]; usuarios:any[]=[]; reportes:any[]=[]; historial:any[]=[]; ubicaciones:any[]=[]; roles:any[]=[]; categorias:any[]=[]; tipos:any[]=[]; asociaciones:any[]=[]; horarios:any[]=[]; grupos:any[]=[];
 editor: 'espacio'|'usuario'|'horario'|null=null; seleccionado:any=null; rolEditor=0;
 get cuentaEstudiante(){return this.roles.some(x=>x.idRol===this.rolEditor&&x.rol==='Estudiante');}
 ngOnInit(){void this.cargar();}
 async salir(e:Event){e.preventDefault();try{await this.api.salir();}catch(x){this.error=this.api.error(x);this.cdr.markForCheck();}}
 async cargar(){try{this.error='';const [r,s,e,u,p,h,ub,ro,ca,ti,as,ho,g]=await Promise.all(['consultas/resumen','solicitudes','espacios','usuarios','reportes','consultas/historial','ubicacion','rol','categoria','consultas/tipos-espacio','categoria-espacio','horarios','grupos'].map(x=>this.api.get(x)));this.solicitudes=s;this.espacios=e;this.usuarios=u;this.reportes=p;this.historial=h;this.ubicaciones=ub;this.roles=ro;this.categorias=ca;this.tipos=ti;this.asociaciones=as;this.horarios=ho;this.grupos=g;this.resumen={laboratorios:r.espacios,reservas:s.length,pendientes:r.pendientes,aprobadas:r.aprobadas};}catch(e){this.error=this.api.error(e);}finally{this.cdr.markForCheck();}}
 abrirEditor(tipo:'espacio'|'usuario'|'horario',dato:any=null){this.editor=tipo;this.seleccionado=dato;this.rolEditor=dato?.idRol??0;}
 async operacion(fn:()=>Promise<unknown>){if(this.ocupado)return;this.ocupado=true;this.error='';try{await fn();this.editor=null;await this.cargar();}catch(e){this.error=this.api.error(e);}finally{this.ocupado=false;this.cdr.markForCheck();}}
 async guardar(e:Event){e.preventDefault();const f=new FormData(e.target as HTMLFormElement), t=(k:string)=>String(f.get(k)||''), n=(k:string)=>Number(f.get(k)), d=this.seleccionado;
 if(this.editor==='usuario'){const body={carnet:t('carnet'),nombre:t('nombre')||null,apellido:t('apellido')||null,correo:t('correo')||null,telefono:t('telefono')||null,idRol:n('idRol'),contrasena:t('contrasena')||null};await this.operacion(()=>d?this.api.put('usuarios/'+encodeURIComponent(d.carnet),body):this.api.post('usuarios',body));}
 if(this.editor==='espacio'){const body={nombreEspacio:t('nombreEspacio'),idUbicacion:n('idUbicacion'),capacidad:n('capacidad'),diasAnticipacion:n('diasAnticipacion'),carnetUsuario:t('carnetUsuario')||null,estado:t('estado')};await this.operacion(()=>d?this.api.put('espacios/'+d.idEspacio,body):this.api.post('espacios',body));}
 if(this.editor==='horario'){const body={idEspacio:n('idEspacio'),idGrupo:n('idGrupo'),diaSemana:t('diaSemana'),horaInicio:t('horaInicio')+':00',horaFinalizacion:t('horaFinalizacion')+':00',fechaInicioVigencia:t('fechaInicioVigencia'),fechaFinVigencia:t('fechaFinVigencia')};await this.operacion(()=>d?this.api.put('horarios/'+d.idHorario,body):this.api.post('horarios',body));}}
 eliminar(ruta:string){if(confirm('¿Eliminar este registro?'))void this.operacion(()=>this.api.delete(ruta));}
 resolver(id:number,estado:string){const resolucion=estado==='RESUELTA'?prompt('Describe la solución:'):null;if(estado==='RESUELTA'&&!resolucion?.trim())return;void this.operacion(()=>this.api.put('reportes/'+id+'/resolver',{estado,resolucion}));}
 nombreEspacio(id:number){return this.espacios.find(x=>x.idEspacio===id)?.nombreEspacio||id;}
 nombreTipo(id: number) {
    return this.asociaciones
        .filter(x => x.idEspacio === id)
        .map(x => this.formatearTipo(x.categoria))
        .join(', ') || 'Sin categoría';
}

formatearTipo(tipo: string): string {
    const nombres: Record<string, string> = {
        Aula_de_computo: 'Aula de cómputo',
        Laboratorio_de_Quimica: 'Laboratorio de Química',
        Laboratorio_de_Fisica: 'Laboratorio de Física',
        Laboratorio_de_Biologia: 'Laboratorio de Biología',
        Laboratorio_de_Medicina: 'Laboratorio de Medicina',
        Laboratorio_de_Ingenieria_Industrial: 'Laboratorio de Ingeniería Industrial'
    };

    return nombres[tipo] || tipo.replace(/_/g, ' ');
}
 asignarCategoria(e:Event,id:number){e.preventDefault();const f=new FormData(e.target as HTMLFormElement);void this.operacion(()=>this.api.post('categoria-espacio',{idEspacio:id,idCategoria:Number(f.get('idCategoria')),categoria:f.get('categoria')}));}

  // vista activa por defecto al cargar el panel
  vistaActual: Vista = 'inicio';
  // titulos correspondientes a cada seccion del menu
  titulos: Record<Vista, string> = {
    inicio: 'Panel del administrador',
    solicitudes: 'Solicitudes',
    laboratorios: 'Espacios académicos',
    usuarios: 'Usuarios',
    reportes: 'Reportes de incidencias',
    historial: 'Historial de actividades', horarios:'Horarios ordinarios'
  };
  // valores iniciales la api proporcionara los totales reales
  resumen = { laboratorios: 0, reservas: 0, pendientes: 0, aprobadas: 0 };
  // cambia la vista activa al seleccionar una opcion del menu
  mostrarVista(vista: Vista, evento: Event): void {
    evento.preventDefault();
    this.vistaActual = vista;
    void this.cargar();
  }
// soliicitud de la reserva 
// Lista vacía. Los datos vendrán de la API.
solicitudes: SolicitudReserva[] = [];

// Filtro de solicitudes
filtroEstado: string = 'todas';

// Solicitud seleccionada
solicitudSeleccionada: SolicitudReserva | null = null;

// Control de ventanas
modalRechazo: boolean = false;
modalAceptar: boolean = false;
modalDetalles: boolean = false;

// Motivo del rechazo
motivoRechazo: string = '';

// Mensajes
mensajeSolicitud: string = '';


// Filtrar solicitudes por estado

get solicitudesFiltradas(): SolicitudReserva[] {

    if (this.filtroEstado === 'todas') {
        return this.solicitudes;
    }

    return this.solicitudes.filter(solicitud =>
        solicitud.estado === this.filtroEstado
    );

}


// Cambiar filtro

cambiarFiltro(event: Event): void {
    const select = event.target as HTMLSelectElement;
    this.filtroEstado = select.value;
}
// Abrir detalles
verDetalles(solicitud: SolicitudReserva): void {
    this.cerrarModales();
    this.solicitudSeleccionada = solicitud;
    this.modalDetalles = true;
}
// Abrir ventana de aceptación
abrirAceptacion(solicitud: SolicitudReserva): void {
    if (solicitud.estado !== 'pendiente') {
        return;
    }
    this.cerrarModales();
    this.solicitudSeleccionada = solicitud;
    this.modalAceptar = true;
}
// Abrir ventana de rechazo
abrirRechazo(solicitud: SolicitudReserva): void {
    if (solicitud.estado !== 'pendiente') {
        return;
    }
    this.cerrarModales();
    this.solicitudSeleccionada = solicitud;
    this.motivoRechazo = '';
    this.modalRechazo = true;
}
// Actualizar motivo del rechazo
actualizarMotivo(event: Event): void {
    const textarea = event.target as HTMLTextAreaElement;
    this.motivoRechazo = textarea.value;
}
// Confirmar aceptación
confirmarAceptacion(): void {
    if (!this.solicitudSeleccionada ||
        this.solicitudSeleccionada.estado !== 'pendiente') {
        return;
    }
    const id=this.solicitudSeleccionada.id; const motivo=this.motivoRechazo;
    void this.operacion(async()=>{await this.api.put('solicitudes/'+id+'/decision',{estado:'APROBADA',motivoRechazo:motivo||null});this.mensajeSolicitud='Solicitud actualizada.';this.cerrarModales();});
}
// Confirmar rechazo
confirmarRechazo(): void {
    if (!this.solicitudSeleccionada ||
        this.solicitudSeleccionada.estado !== 'pendiente' ||
        !this.motivoRechazo.trim()) {
        return;
    }
    const id=this.solicitudSeleccionada.id; const motivo=this.motivoRechazo;
    void this.operacion(async()=>{await this.api.put('solicitudes/'+id+'/decision',{estado:'RECHAZADA',motivoRechazo:motivo||null});this.mensajeSolicitud='Solicitud actualizada.';this.cerrarModales();});
}
// Cerrar todas las ventanas
cerrarModales(): void {
    this.modalRechazo = false;
    this.modalAceptar = false;
    this.modalDetalles = false;
    this.solicitudSeleccionada = null;
    this.motivoRechazo = '';
}
}
interface SolicitudReserva {
    id: number;
    docente: string;
    laboratorio: string;
    fecha: string;
    horaInicio: string;
    horaFin: string;
    asignatura: string;
    cantidadEstudiantes: number;
    motivo: string;
    equipo: string;
    estado: 'pendiente' | 'aprobada' | 'rechazada' | 'cancelada';
    motivoRechazo?: string;
    tipoSolicitud?: string;
    justificacion?: string;
    
}