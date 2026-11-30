// importaciones de angular y librerias externas
import { Component, ElementRef, ViewChild, OnDestroy, ChangeDetectorRef, inject, OnInit } from '@angular/core';
import { ApiService } from '../api.service';

import { Calendar } from '@fullcalendar/core';
import timeGridPlugin from '@fullcalendar/timegrid';
import esLocale from '@fullcalendar/core/locales/es';

// tipo que define las vistas disponibles en el panel
type Vista = 'inicio' | 'laboratorios' | 'calendario' | 'reservas' | 'solicitudes' | 'estudiantes' | 'reportes';
// estructura basica de una opcion para los select
interface Opcion { id: string; nombre: string; }
// un espacio es una opcion que pertenece a un tipo de espacio
interface Espacio extends Opcion { tipoId: string; }
// datos de un estudiante
interface Estudiante { carnet: string; nombre: string; apellido: string; correo: string; codigoCarrera: string; }

// decorador que configura el componente
@Component({
    // nombre de la etiqueta html del componente
    selector: 'app-docentes',
    // componente independiente sin modulo
    standalone: true,
    // permite usar enlaces de rutas en la plantilla
    imports: [],
    // archivo html de la vista
    templateUrl: './docentes.component.html',
    // archivo de estilos del componente
    styleUrl: './docentes.component.css'
})
export class DocentesComponent implements OnDestroy, OnInit {
    // inyeccion del detector de cambios para actualizar la vista manualmente
    private cdr = inject(ChangeDetectorRef);
    private api=inject(ApiService);
    recursosCatalogo:any[]=[]; recursoEspacio=0; recursosTexto=''; filtroRecurso=''; filtroFecha='';filtroInicio='';filtroFin='';ocupacionesFiltro:any[]=[]; filtroAplicado=false;
    async consultarFranja(){if(!this.filtroFecha||!this.filtroInicio||!this.filtroFin||this.filtroInicio>=this.filtroFin){this.error='Seleccione fecha y una franja válida.';return;}try{this.ocupacionesFiltro=await this.api.get<any[]>('consultas/calendario?desde='+this.filtroFecha+'&hasta='+this.filtroFecha);this.filtroAplicado=true;this.error='';}catch(e){this.error=this.api.error(e);}finally{this.cdr.markForCheck();}}
    limpiarFranja(){this.filtroAplicado=false;this.ocupacionesFiltro=[];this.filtroFecha='';this.filtroInicio='';this.filtroFin='';}
    recursosDe(id:number){return this.recursosCatalogo.filter(r=>r.idEspacio===id);}
    get espaciosFiltrados(){return this.espaciosTodos.filter(e=>(!this.filtroRecurso.trim()||this.recursosDe(e.id).some(r=>String(r.nombre).toLowerCase().includes(this.filtroRecurso.trim().toLowerCase())))&&(!this.filtroAplicado||(e.estado==='Disponible'&&!this.ocupacionesFiltro.some(o=>o.idEspacio===e.id&&o.start.slice(11,16)<this.filtroFin&&o.end.slice(11,16)>this.filtroInicio))));}
    get faltantes(){return this.recursosTexto.split(',').map(x=>x.trim()).filter(x=>x&&!this.recursosDe(this.recursoEspacio).some(r=>String(r.nombre).toLowerCase()===x.toLowerCase()));}
    async editarReserva(s:any){const fecha=prompt('Fecha (AAAA-MM-DD)',s.fecha);if(!fecha)return;const inicio=prompt('Hora inicial (HH:MM)',s.horaInicio.slice(0,5));if(!inicio)return;const fin=prompt('Hora final (HH:MM)',s.horaFin.slice(0,5));if(!fin)return;const j=prompt('Justificación',s.justificacion??'');if(!j?.trim())return;const g=this.grupos.find(x=>x.idGrupo===s.idGrupo);if(!g)return;try{await this.api.put('solicitudes/'+s.id,{fecha,horaInicio:inicio+':00',horaFin:fin+':00',idEspacio:s.idEspacio,idGrupo:s.idGrupo,idMotivo:s.idMotivo,codigoAsignatura:g.codigoAsignatura,tipoSolicitud:'Extraordinaria',justificacion:j,recursosRequeridos:s.recursosRequeridos});await this.cargar();this.calendario?.refetchEvents();}catch(e){this.error=this.api.error(e);this.cdr.markForCheck();}}
    async verHistorial(id:number){try{const h=await this.api.get<any[]>('solicitudes/'+id+'/historial');alert(h.map(x=>`${x.fechaHora} · ${x.modificacion} · ${x.carnetUsuario}`).join('\n')||'Sin eventos');}catch(e){this.error=this.api.error(e);this.cdr.markForCheck();}}
    error=''; ocupado=false; espaciosTodos:any[]=[]; reservas:any[]=[]; motivos:any[]=[]; grupos:any[]=[]; carreras:any[]=[]; reportes:any[]=[]; registrados:any[]=[]; horarios:any[]=[]; grupoReserva=''; grupoExcel=''; carreraExcel=''; asignaturaReserva=''; filtroReportes='todos';
    get disponibles(){return this.espaciosTodos.filter(x=>x.estado==='Disponible').length;}
    get reservasHoy(){const hoy=new Date();const fecha=`${hoy.getFullYear()}-${String(hoy.getMonth()+1).padStart(2,'0')}-${String(hoy.getDate()).padStart(2,'0')}`;return this.reservas.filter(x=>x.fecha===fecha&&x.estado==='aprobada').length;}
    get pendientes(){return this.reservas.filter(x=>x.estado==='pendiente').length;}
    get reportesPendientes(){return this.reportes.filter(x=>x.estado!=='RESUELTA').length;}
    get reportesFiltrados(){return this.reportes.filter(x=>this.filtroReportes==='todos'||x.estado===this.filtroReportes);}
    get gruposReserva(){return this.grupos.filter(x=>x.codigoAsignatura===this.asignaturaReserva);}
    get cantidadGrupo(){return this.grupos.find(x=>String(x.idGrupo)===this.grupoReserva)?.cantidadEstudiantes||0;}
    ngOnInit(){void this.cargar();}
    async salir(e:Event){e.preventDefault();try{await this.api.salir();}catch(x){this.error=this.api.error(x);this.cdr.markForCheck();}}
    async cargar(){try{this.error='';const [t,a,e,et,m,g,c,s,p,h,rc]=await Promise.all(['consultas/tipos-espacio','asignatura','consultas/espacios','consultas/espacios-por-tipo','motivo','grupos','carrera','solicitudes','reportes','horarios','consultas/recursos-espacio'].map(x=>this.api.get(x)));this.recursosCatalogo=rc;this.tiposEspacio=t;this.asignaturas=a.map((x:any)=>({id:x.codigoAsignatura,nombre:x.nombre}));this.espaciosTodos=e;this.espacios=et.map((x:any)=>({...x,id:String(x.id)}));this.motivos=m;this.grupos=g;this.carreras=c;this.reservas=s;this.reportes=p;this.horarios=h;}catch(e){this.error=this.api.error(e);}finally{this.cdr.markForCheck();}}
    nombreEspacio(id:number){return this.espaciosTodos.find(x=>x.id===id)?.nombre||id;}
    async cancelar(id:number){if(!confirm('¿Cancelar la reserva?')||this.ocupado)return;this.ocupado=true;try{await this.api.put('solicitudes/'+id+'/cancelar',{});await this.cargar();this.calendario?.refetchEvents();}catch(e){this.error=this.api.error(e);}finally{this.ocupado=false;this.cdr.markForCheck();}}
    async crearGrupo(e:Event){e.preventDefault();if(this.ocupado)return;const form=e.target as HTMLFormElement,f=new FormData(form);this.ocupado=true;try{await this.api.post('grupos',{grupo:f.get('grupo'),codigoAsignatura:f.get('codigoAsignatura')});form.reset();await this.cargar();}catch(x){this.error=this.api.error(x);}finally{this.ocupado=false;this.cdr.markForCheck();}}
    async cambiarGrupoExcel(e:Event){this.grupoExcel=(e.target as HTMLSelectElement).value;this.limpiarVistaExcel();await this.cargarEstudiantes();}
    async cargarEstudiantes(){const id=this.grupoExcel;this.registrados=[];try{if(id){const datos=await this.api.get('grupos/'+id+'/estudiantes');if(id===this.grupoExcel)this.registrados=datos;}}catch(e){this.error=this.api.error(e);}finally{this.cdr.markForCheck();}}
    async importar(){if(this.ocupado||!this.grupoExcel||!this.estudiantes.length)return;this.ocupado=true;try{const datos=this.estudiantes.map(x=>({...x,codigoCarrera:x.codigoCarrera||this.carreraExcel}));if(datos.some(x=>!x.codigoCarrera))throw new Error('Selecciona una carrera para las filas sin código.');await this.api.post('grupos/'+this.grupoExcel+'/estudiantes',datos);this.mensajeExcel='Estudiantes guardados.';this.errorExcel=false;await this.cargarEstudiantes();await this.cargar();}catch(e){this.mensajeExcel=this.api.error(e);this.errorExcel=true;}finally{this.ocupado=false;this.cdr.markForCheck();}}
    async quitar(carnet:string){if(this.ocupado||!confirm('¿Retirar estudiante del grupo?'))return;this.ocupado=true;try{await this.api.delete('grupos/'+this.grupoExcel+'/estudiantes/'+encodeURIComponent(carnet));await this.cargarEstudiantes();await this.cargar();}catch(e){this.error=this.api.error(e);}finally{this.ocupado=false;this.cdr.markForCheck();}}
    // vista que se muestra actualmente
    vistaActual: Vista = 'inicio';
    // titulo que se muestra segun la vista
    titulos: Record<Vista, string> = {
        inicio: 'Inicio', laboratorios: 'Espacios académicos', calendario: 'Calendario',
        reservas: 'Mis reservas', solicitudes: 'Solicitudes',
        estudiantes: 'Gestión de estudiantes', reportes: 'Reportes de incidencias'
    };
    // descripcion que acompaña a cada titulo
    descripciones: Record<Vista, string> = {
        inicio: 'Resumen general del panel de reservas',
        laboratorios: 'Consulta los espacios académicos disponibles',
        calendario: 'Consulta la programación de los espacios académicos',
        reservas: 'Consulta tus reservas registradas',
        solicitudes: 'Realiza una nueva solicitud de reserva',
        estudiantes: 'Administra los estudiantes de tus asignaturas y grupos',
        reportes: 'Registra y consulta incidencias en los espacios académicos'
    };

    // catalogos vacios que se completaran con respuestas de la api
    // lista de tipos de espacio
    tiposEspacio: Opcion[] = [];
    // lista de asignaturas
    asignaturas: Opcion[] = [];
    // lista completa de espacios
    espacios: Espacio[] = [];
    // espacios filtrados para el formulario de solicitud
    espaciosSolicitud: Espacio[] = [];
    // espacios filtrados para el formulario de reporte
    espaciosReporte: Espacio[] = [];
    // mensaje de estado del formulario de reserva
    mensajeReserva = '';
    // mensaje de estado del formulario de reporte
    mensajeReporte = '';

    // referencia al elemento html donde se dibuja el calendario
    @ViewChild('contenedorCalendario') contenedorCalendario?: ElementRef<HTMLElement>;
    // instancia del calendario cuando ya fue creado
    private calendario: Calendar | null = null;
    // id del cuadro de animacion pendiente para poder cancelarlo
    private cuadroPendiente = 0;

    // cambia la vista activa del panel
    mostrarVista(vista: Vista, evento: Event): void {
        // evita que el enlace recargue la pagina
        evento.preventDefault();
        // guarda la vista seleccionada
        this.vistaActual = vista;
        void this.cargar();
        // fuerza la actualizacion del html para que el contenedor exista
        this.cdr.detectChanges();
        // si la vista es el calendario hay que dibujarlo
        if (vista === 'calendario') {
            // cancela cualquier dibujo pendiente anterior
            cancelAnimationFrame(this.cuadroPendiente);
            // espera al siguiente cuadro para que el contenedor ya tenga tamaño
            this.cuadroPendiente = requestAnimationFrame(() => {
                // verifica que el usuario siga en la vista del calendario
                if (this.vistaActual === 'calendario') this.mostrarCalendario();
            });
        }
    }

    // crea o actualiza el calendario
    private mostrarCalendario(): void {
        // si ya existe solo se ajusta su tamaño
        if (this.calendario) {
            this.calendario.updateSize();
            this.calendario.refetchEvents();
            return;
        }
        // si el contenedor no existe se detiene la funcion
        if (!this.contenedorCalendario) return;
        // crea el calendario dentro del contenedor
        this.calendario = new Calendar(this.contenedorCalendario.nativeElement, {
            // plugin para la vista de horas por semana
            plugins: [timeGridPlugin],
            // vista semanal por horas e idioma español
            initialView: 'timeGridWeek', locale: esLocale,
            // zona horaria local lunes como primer dia y sin fines de semana
            timeZone: 'local', firstDay: 1, weekends: true,
            // horario visible de 7 am a 6 pm
            slotMinTime: '06:00:00', slotMaxTime: '22:00:00',
            // bloques de 30 minutos con etiqueta cada hora
            slotDuration: '00:30:00', slotLabelInterval: '01:00:00',
            // sin fila de todo el dia altura automatica e indicador de hora actual
            views: {
              timeGridWeek: {
              allDaySlot: false
              }
                  },

height: 'auto',
nowIndicator: true,
            // calendario de solo lectura y se muestra la hora de fin del evento
            editable: false, selectable: false, displayEventEnd: true,
            // barra superior con titulo y botones de navegacion
            headerToolbar: { left: 'title', center: '', right: 'prev,next today' },
            // texto del boton para volver a hoy
            buttonText: { today: 'Hoy' },
            // formato de los encabezados de dia
            dayHeaderFormat: { weekday: 'short', day: 'numeric', month: 'short' },
            // formato de 24 horas en las etiquetas laterales
            slotLabelFormat: { hour: '2-digit', minute: '2-digit', hour12: false },
            // formato de 24 horas en los eventos
            eventTimeFormat: { hour: '2-digit', minute: '2-digit', hour12: false },
            // la api proporcionara las reservas aprobadas
            events: (info, success, failure) => {
                this.api.get<any[]>('consultas/calendario?desde='+info.startStr.slice(0,10)+'&hasta='+info.endStr.slice(0,10)).then(datos=>success(datos.map(x=>({...x,id:String(x.id)})))).catch(e=>{this.error=this.api.error(e);this.cdr.markForCheck();failure(e);});
            }
        });
        // dibuja el calendario en pantalla
        this.calendario.render();
    }

    // filtra los espacios segun el tipo elegido en el select
    cambiarTipo(evento: Event, reporte: boolean): void {
        // obtiene el id del tipo seleccionado
        const id = (evento.target as HTMLSelectElement).value;
        // deja solo los espacios que pertenecen a ese tipo
        const lista = this.espacios.filter(espacio => espacio.tipoId === id);
        // asigna la lista al formulario de reporte o al de solicitud
        if (reporte) this.espaciosReporte = lista;
        else this.espaciosSolicitud = lista;
    }

    // funcion temporal mientras no exista conexion con la api
    async pendienteApi(evento: Event, reporte: boolean): Promise<void> {
        evento.preventDefault(); if(this.ocupado)return;const form=evento.target as HTMLFormElement;const f=new FormData(form),t=(k:string)=>String(f.get(k)||'');this.ocupado=true;
        try { if(reporte){const descripcion=[`Inspección: ${t('fecha_inspeccion')} ${t('hora_inspeccion')}`,`Momento: ${t('momento')}`,`Incidencia: ${t('tipo_incidencia')}`,`Estado del equipo: ${t('estado_equipo')}`,`Equipo: ${t('equipo_afectado')}`,`Inventario: ${t('codigo_inventario')}`,t('descripcion')].join(' | ');await this.api.post('reportes',{idEspacio:Number(t('laboratorio')),descripcion,evidencia:null});this.mensajeReporte='Reporte registrado.';}else{if(t('hora_fin')<=t('hora_inicio'))throw new Error('La hora final debe ser posterior a la inicial.');if(!t('justificacion').trim())throw new Error('Debe indicar la justificación de la reserva extraordinaria.');await this.api.post('solicitudes',{tipoSolicitud:'Extraordinaria',recursosRequeridos:t('recursos_requeridos'),justificacion:t('justificacion').trim()||null,fecha:t('fecha'),horaInicio:t('hora_inicio')+':00',horaFin:t('hora_fin')+':00',idEspacio:Number(t('laboratorio')),idMotivo:Number(t('motivo')),idGrupo:Number(t('grupo')),codigoAsignatura:t('asignatura')});this.mensajeReserva='Solicitud registrada.';this.recursosTexto='';this.recursoEspacio=0;this.grupoReserva='';this.asignaturaReserva='';}form.reset();await this.cargar();this.calendario?.refetchEvents();}
        catch(e){if(reporte)this.mensajeReporte=this.api.error(e);else this.mensajeReserva=this.api.error(e);}finally{this.ocupado=false;this.cdr.markForCheck();}
    }

    // lectura local del excel solo para vista previa sin guardar ni enviar datos
    // archivo seleccionado por el usuario
    archivoExcel: File | null = null;
    // lista de estudiantes leidos del excel
    estudiantes: Estudiante[] = [];
    // indica si se esta leyendo el archivo en este momento
    leyendoExcel = false;
    // mensaje de resultado o de error de la lectura
    mensajeExcel = '';
    // indica si el mensaje actual es un error
    errorExcel = false;
    // contador para ignorar lecturas viejas si el usuario cambia de archivo
    private revisionExcel = 0;

    // reinicia todo lo relacionado con la vista previa del excel
    limpiarVistaExcel(): void {
        // invalida cualquier lectura que siga en proceso
        this.revisionExcel++;
        // vacia la lista de estudiantes
        this.estudiantes = [];
        // borra el mensaje
        this.mensajeExcel = '';
        // quita el estado de error
        this.errorExcel = false;
    }

    // se ejecuta cuando el usuario elige un archivo
    seleccionarExcel(evento: Event): void {
        // limpia la vista previa anterior
        this.limpiarVistaExcel();
        // guarda el primer archivo elegido o null si no hay ninguno
        this.archivoExcel = (evento.target as HTMLInputElement).files?.[0] ?? null;
        // avisa al usuario que ya puede previsualizar
        if (this.archivoExcel) this.mensajeExcel = 'Archivo seleccionado. Puedes previsualizarlo.';
    }

    // quita tildes mayusculas y simbolos para comparar encabezados
    private normalizar(texto: string): string {
        // separa las letras de sus tildes y elimina las tildes
        return texto.normalize('NFD').replace(/[\u0300-\u036f]/g, '')
            // pasa a minusculas y deja solo letras y numeros
            .toLowerCase().replace(/[^a-z0-9]/g, '');
    }

    // lee el archivo excel y arma la lista de estudiantes
    async leerExcel(): Promise<void> {
        // toma el archivo actual
        const archivo = this.archivoExcel;
        // sale si no hay archivo o si ya se esta leyendo
        if (!archivo || this.leyendoExcel) return;
        // guarda la revision actual para detectar cambios durante la lectura
        const revision = this.revisionExcel;
        // marca que la lectura comenzo
        this.leyendoExcel = true;
        // reinicia el estado antes de leer
        this.estudiantes = [];
        this.errorExcel = false;
        this.mensajeExcel = '';
        // bloque para capturar cualquier error de lectura
        try {
            // valida que la extension sea xlsx o xls
            if (!/\.(xlsx|xls)$/i.test(archivo.name)) throw new Error('Selecciona un archivo XLSX o XLS.');
            // La librería solo se carga al previsualizar un archivo para aligerar el panel.
            const XLSX = await import('xlsx');
            // lee el contenido del archivo en binario
            const contenido = await archivo.arrayBuffer();
            // si el usuario cambio de archivo mientras tanto se cancela
            if (revision !== this.revisionExcel) return;
            // convierte el binario en un libro de excel
            const libro = XLSX.read(contenido, { type: 'array' });
            // toma la primera hoja del libro
            const hoja = libro.Sheets[libro.SheetNames[0]];
            // valida que la hoja exista
            if (!hoja) throw new Error('El archivo no contiene hojas.');
            // convierte la hoja en filas con los encabezados como llaves
            const filas = XLSX.utils.sheet_to_json<Record<string, string>>(hoja, { defval: '', raw: false });
            // valida que la hoja tenga datos
            if (!filas.length) throw new Error('La hoja de Excel está vacía.');
            // obtiene los nombres de las columnas de la primera fila
            const encabezados = Object.keys(filas[0]);
            // funcion que busca la columna cuyo nombre normalizado coincida con alguna opcion
            const buscar = (opciones: string[]) => encabezados.find(e => opciones.includes(this.normalizar(e)));
            // busca la columna del carnet
            const carnetCol = buscar(['carnet', 'carnetestudiantil']);
            // busca la columna del nombre
            const nombreCol = buscar(['nombre', 'nombres', 'nombrecompleto']);
            // busca la columna del correo
            const apellidoCol = buscar(['apellido','apellidos']);
            const carreraCol = buscar(['codigocarrera','carrera']);
            const correoCol = buscar(['correoelectronico', 'correo', 'email', 'emailinstitucional']);
            // exige que las tres columnas existan
            if (!carnetCol || !nombreCol || !apellidoCol || !correoCol) throw new Error('El Excel debe contener Carnet, Nombre, Apellido y Correo electrónico.');
            // conjunto para detectar carnets repetidos
            const vistos = new Set<string>();
            // lista final de estudiantes validos
            const lista: Estudiante[] = [];
            // contador de filas descartadas
            let omitidas = 0;
            // recorre cada fila del excel
            for (const fila of filas) {
                // extrae y limpia el carnet
                const carnet = String(fila[carnetCol] ?? '').trim();
                // extrae y limpia el nombre
                const nombre = String(fila[nombreCol] ?? '').trim();
                // extrae y limpia el correo
                const apellido = String(fila[apellidoCol] ?? '').trim();
                const codigoCarrera = carreraCol ? String(fila[carreraCol] ?? '').trim() : '';
                const correo = String(fila[correoCol] ?? '').trim();
                // ignora las filas totalmente vacias sin contarlas como omitidas
                if (!carnet && !nombre && !correo) continue;
                // omite filas incompletas con correo invalido o con carnet repetido
                if (!carnet || !nombre || !apellido || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(correo) || vistos.has(carnet.toUpperCase())) {
                    // cuenta la fila omitida
                    omitidas++;
                    // pasa a la siguiente fila
                    continue;
                }
                // registra el carnet como ya visto
                vistos.add(carnet.toUpperCase());
                // agrega el estudiante a la lista
                lista.push({ carnet, nombre, apellido, correo, codigoCarrera });
            }
            // valida que haya al menos un estudiante valido
            if (!lista.length) throw new Error('No se encontraron estudiantes válidos.');
            // guarda la lista para mostrarla en la vista previa
            this.estudiantes = lista;
            // muestra el resumen de la lectura
            this.mensajeExcel = `${lista.length} estudiantes en vista previa. ${omitidas} filas omitidas. No se han guardado datos.`;
        } catch (error) {
            // solo muestra el error si la lectura sigue siendo la vigente
            if (revision === this.revisionExcel) {
                // activa el estado de error
                this.errorExcel = true;
                // usa el mensaje del error o uno generico
                this.mensajeExcel = error instanceof Error ? error.message : 'No se pudo leer el archivo.';
            }
        } finally {
            // marca que la lectura termino
            this.leyendoExcel = false;
            // avisa a angular que la vista debe revisarse
            this.cdr.markForCheck();
        }
    }

    // limpieza al destruir el componente
    ngOnDestroy(): void {
        // invalida lecturas de excel pendientes
        this.revisionExcel++;
        // cancela el dibujo del calendario si estaba pendiente
        cancelAnimationFrame(this.cuadroPendiente);
        // destruye el calendario para liberar memoria
        this.calendario?.destroy();
    }
}