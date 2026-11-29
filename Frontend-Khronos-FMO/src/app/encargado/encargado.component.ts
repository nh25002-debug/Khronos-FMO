import { Component, inject, OnInit, OnDestroy, ViewChild, ElementRef, ChangeDetectorRef } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Calendar } from '@fullcalendar/core';
import timeGridPlugin from '@fullcalendar/timegrid';
import esLocale from '@fullcalendar/core/locales/es';
import { ApiService } from '../api.service';
// vistas disponibles del panel encargado
type Vista = 'inicio' | 'solicitudes' | 'laboratorios' | 'calendario' | 'disponibilidad' | 'bloqueos' | 'mantenimiento' | 'recursos' | 'reportes' | 'historial';
// estructura de los datos del panel
interface Panel {
    espacios: any[];
    disponibilidad: any[];
    bloqueos: any[];
    recursos: any[];
    catalogo: any[];
    reportes: any[];
    historial: any[];
    horarios: any[];
}
// configuracion del componente encargado
@Component({
    selector: 'app-encargado',
    standalone: true,
    imports: [FormsModule],
    templateUrl: './encargado.component.html',
    styleUrl: './encargado.component.css'
})
export class EncargadoComponent implements OnInit, OnDestroy {
    // servicios utilizados por el componente
    private api = inject(ApiService);
    private cdr = inject(ChangeDetectorRef);
    // opciones del menu lateral
    menu: { id: Vista; titulo: string; icono: string }[] = [
        {
            id: 'inicio',
            titulo: 'Inicio',
            icono: 'hogar.png'
        },
        {
            id: 'solicitudes',
            titulo: 'Solicitudes',
            icono: 'sugerencia.png'
        },
        {
            id: 'laboratorios',
            titulo: 'Mis espacios académicos',
            icono: 'dispositivos.png'
        },
        {
            id: 'calendario',
            titulo: 'Calendario',
            icono: 'dias-del-calendario.png'
        },
        {
            id: 'disponibilidad',
            titulo: 'Disponibilidad',
            icono: 'disponibilidad.png'
        },
        {
            id: 'bloqueos',
            titulo: 'Bloqueos temporales',
            icono: 'calendario-reloj.png'
        },
        {
            id: 'mantenimiento',
            titulo: 'Mantenimiento',
            icono: 'mantenimiento.png'
        },
        {
            id: 'recursos',
            titulo: 'Recursos',
            icono: 'compu-blanca.png'
        },
        {
            id: 'reportes',
            titulo: 'Incidencias',
            icono: 'reporte.png'
        },
        {
            id: 'historial',
            titulo: 'Historial de reservas',
            icono: 'reloj-historial.png'
        }
    ];
    // vista inicial del panel
    vista: Vista = 'inicio';
    // almacenamiento de los datos del encargado
    datos: Panel = {
        espacios: [],
        disponibilidad: [],
        bloqueos: [],
        recursos: [],
        catalogo: [],
        reportes: [],
        historial: [],
        horarios: []
    };
    // almacenamiento de las solicitudes de reserva
    solicitudes: any[] = [];
    // mensajes y estado de las operaciones
    error = '';
    mensaje = '';
    ocupado = false;
    // filtros de solicitudes y calendario
    filtro = 'todas';
    espacio = 0;
    fecha = '';
    // formulario de disponibilidad
    disponibilidad = {
        id: 0,
        idEspacio: 0,
        horario: '',
        estado: 'Disponible'
    };
    // formulario de recursos
    recurso = {
        idEspacio: 0,
        idRecurso: 0,
        cantidad: 1
    };
    // formulario de bloqueos temporales
    bloqueo = {
        idEspacio: 0,
        fecha: '',
        horaInicio: '07:00',
        horaFin: '08:00',
        motivo: ''
    };
    // instancia del calendario
    private calendario: Calendar | null = null;
    // configuracion del calendario de reservas
    @ViewChild('contenedorCalendario')
    set contenedorCalendario(ref: ElementRef<HTMLElement> | undefined) {
        // eliminar la instancia anterior del calendario
        this.calendario?.destroy();
        this.calendario = null;
        if (!ref) return;
        // crear una nueva instancia del calendario
        this.calendario = new Calendar(ref.nativeElement, {
            plugins: [timeGridPlugin],
            initialView: 'timeGridWeek',
            locale: esLocale,
            firstDay: 1,
            timeZone: 'local',
            slotMinTime: '07:00:00',
            slotMaxTime: '19:00:00',
            height: 'auto',
            editable: false,
            selectable: false,
            displayEventEnd: true,
            // botones de navegacion del calendario
            headerToolbar: {
                left: 'title',
                center: '',
                right: 'prev,next today'
            },
            // formato de las horas
            eventTimeFormat: {
                hour: '2-digit',
                minute: '2-digit',
                hour12: false
            },
            // mostrar las reservas aprobadas en el calendario
            events: (_info, success) => success(
                this.solicitudes
                    .filter(s =>
                        s.estado === 'aprobada' &&
                        (!this.espacio || s.idEspacio === this.espacio)
                    )
                    .map(s => ({
                        id: String(s.id),
                        title: s.laboratorio + ' · ' + s.asignatura,
                        start: s.fecha + 'T' + s.horaInicio,
                        end: s.fecha + 'T' + s.horaFin,
                        backgroundColor: '#800d2b',
                        borderColor: '#800d2b'
                    }))
            )
        });
        // mostrar el calendario
        this.calendario.render();
    }
    // cargar los datos al iniciar el componente
    ngOnInit() {
        void this.cargar();
    }
    // eliminar el calendario al destruir el componente
    ngOnDestroy() {
        this.calendario?.destroy();
    }
    // actualizar los eventos del calendario
    actualizarCalendario() {
        this.calendario?.refetchEvents();
    }
    // navegar hacia una fecha especifica
    irAFecha() {
        if (this.fecha) {
            this.calendario?.gotoDate(this.fecha);
        }
    }
    // obtener el titulo de la vista seleccionada
    get titulo() {
        return this.menu.find(x => x.id === this.vista)?.titulo ?? 'Inicio';
    }
    // obtener la cantidad de solicitudes pendientes
    get pendientes() {
        return this.solicitudes.filter(x => x.estado === 'pendiente').length;
    }
    // obtener la cantidad de solicitudes aprobadas
    get aprobadas() {
        return this.solicitudes.filter(x => x.estado === 'aprobada').length;
    }
    // filtrar las solicitudes por estado y espacio
    get filtradas() {
        return this.solicitudes.filter(x =>
            (this.filtro === 'todas' || x.estado === this.filtro) &&
            (!this.espacio || x.idEspacio === this.espacio)
        );
    }
    // obtener los eventos aprobados segun la fecha y el espacio
    get eventos() {
        return this.solicitudes
            .filter(x =>
                x.estado === 'aprobada' &&
                (!this.fecha || x.fecha === this.fecha) &&
                (!this.espacio || x.idEspacio === this.espacio)
            )
            .sort((a, b) =>
                (a.fecha + a.horaInicio).localeCompare(b.fecha + b.horaInicio)
            );
    }
    // obtener el nombre de un espacio
    nombre(id: number) {
        return this.datos.espacios.find(x => x.idEspacio === id)?.nombreEspacio
            ?? ('Espacio ' + id);
    }
    // reemplazar los guiones bajos de los estados
    etiqueta(estado: unknown) {
        return String(estado ?? 'Sin estado').replaceAll('_', ' ');
    }
    // cambiar la vista del panel encargado
    cambiar(v: Vista) {
        this.vista = v;
        this.error = '';
        this.mensaje = '';
        this.espacio = 0;
    }
    // consultar los datos del encargado desde la api
    private async leer() {
        const [datos, solicitudes] = await Promise.all([
            this.api.get<Panel>('encargado'),
            this.api.get<any[]>('solicitudes')
        ]);
        this.datos = datos;
        this.solicitudes = solicitudes;
        this.actualizarCalendario();
    }
    // cargar y actualizar la informacion del panel
    async cargar() {
        if (this.ocupado) return;
        this.ocupado = true;
        this.error = '';
        try {
            await this.leer();
        } catch (e) {
            this.error = this.api.error(e);
        } finally {
            this.ocupado = false;
            this.cdr.markForCheck();
        }
    }
    // ejecutar operaciones y controlar los mensajes
    private async ejecutar(
        accion: () => Promise<unknown>,
        mensaje: string
    ) {
        if (this.ocupado) return;
        this.ocupado = true;
        this.error = '';
        this.mensaje = '';
        try {
            await accion();
            this.mensaje = mensaje;
            // actualizar los datos despues de guardar
            try {
                await this.leer();
            } catch (e) {
                this.error = 'Cambio guardado; no se pudo actualizar la vista: ' + this.api.error(e);
            }
        } catch (e) {
            this.error = this.api.error(e);
        } finally {
            this.ocupado = false;
            this.cdr.markForCheck();
        }
    }
    // aprobar o rechazar una solicitud de reserva
    async decidir(id: number, estado: 'APROBADA' | 'RECHAZADA') {
        if (this.ocupado) return;
        let motivo: string | null = null;
        // solicitar el motivo cuando se rechaza una solicitud
        if (estado === 'RECHAZADA') {
            motivo = prompt('Motivo del rechazo:');
            if (!motivo?.trim()) return;
        } else if (!confirm('¿Aprobar esta reserva?')) {
            return;
        }
        // enviar la decision a la api
        await this.ejecutar(
            () => this.api.put('solicitudes/' + id + '/decision', {
                estado,
                motivoRechazo: motivo
            }),
            'Solicitud actualizada.'
        );
    }
    // cargar los datos de disponibilidad para editarlos
    editarDisponibilidad(d: any) {
        this.disponibilidad = {
            id: d.idDisponibilidad,
            idEspacio: d.idEspacio,
            horario: d.horario ?? '',
            estado: d.estado
        };
    }
    // limpiar el formulario de disponibilidad
    limpiarDisponibilidad() {
        this.disponibilidad = {
            id: 0,
            idEspacio: 0,
            horario: '',
            estado: 'Disponible'
        };
    }
    // registrar o modificar la disponibilidad de un espacio
    async guardarDisponibilidad() {
        const { id, ...d } = this.disponibilidad;
        // validar los datos ingresados
        if (!d.idEspacio || !d.horario.trim()) return;
        // guardar la disponibilidad en la api
        await this.ejecutar(async () => {
            if (id) {
                await this.api.put('encargado/disponibilidad/' + id, d);
            } else {
                await this.api.post('encargado/disponibilidad', d);
            }
            this.limpiarDisponibilidad();
        }, 'Disponibilidad guardada.');
    }
    // cargar los datos de un recurso para editarlo
    editarRecurso(r: any) {
        this.recurso = {
            idEspacio: r.idEspacio,
            idRecurso: r.idRecurso,
            cantidad: r.cantidad ?? 1
        };
    }
    // guardar la cantidad de recursos de un espacio
    async guardarRecurso() {
        const d = { ...this.recurso };
        // validar el espacio el recurso y la cantidad
        if (
            !d.idEspacio ||
            !d.idRecurso ||
            !Number.isInteger(d.cantidad) ||
            d.cantidad < 1
        ) {
            return;
        }
        // enviar los datos del recurso a la api
        await this.ejecutar(async () => {
            await this.api.post('encargado/recursos', d);
            // limpiar el formulario de recursos
            this.recurso = {
                idEspacio: 0,
                idRecurso: 0,
                cantidad: 1
            };
        }, 'Cantidad del recurso guardada.');
    }
    // registrar un bloqueo temporal de un espacio
    async guardarBloqueo() {
        const d = { ...this.bloqueo };
        // validar los campos del bloqueo
        if (
            !d.idEspacio ||
            !d.fecha ||
            !d.horaInicio ||
            !d.horaFin ||
            !d.motivo.trim()
        ) {
            return;
        }
        // comprobar que la hora final sea posterior a la inicial
        if (d.horaInicio >= d.horaFin) {
            this.error = 'La hora final debe ser posterior a la inicial.';
            return;
        }
        // registrar el bloqueo mediante la api
        await this.ejecutar(async () => {
            await this.api.post('encargado/bloqueos', {
                ...d,
                horaInicio: d.horaInicio.length === 5
                    ? d.horaInicio + ':00'
                    : d.horaInicio,
                horaFin: d.horaFin.length === 5
                    ? d.horaFin + ':00'
                    : d.horaFin
            });
            // limpiar el formulario de bloqueos
            this.bloqueo = {
                idEspacio: 0,
                fecha: '',
                horaInicio: '07:00',
                horaFin: '08:00',
                motivo: ''
            };
        }, 'Bloqueo registrado.');
    }
    // eliminar registros de bloqueos recursos o disponibilidad
    async quitar(
        tipo: 'bloqueos' | 'recursos' | 'disponibilidad',
        espacio: number,
        id: number
    ) {
        // solicitar confirmacion antes de eliminar
        if (!confirm('¿Eliminar este registro?')) return;
        await this.ejecutar(
            () => this.api.delete(`encargado/${tipo}/${espacio}/${id}`),
            'Registro eliminado.'
        );
    }
    // iniciar o finalizar el mantenimiento de un espacio
    async mantenimiento(e: any) {
        // comprobar el estado actual del espacio
        const finalizar = e.estado === 'En_mantenimiento';
        // solicitar el motivo del mantenimiento
        const motivo = prompt(
            finalizar
                ? 'Motivo de finalización del mantenimiento:'
                : 'Motivo del mantenimiento:'
        );
        if (!motivo?.trim()) return;
        // actualizar el estado de mantenimiento mediante la api
        await this.ejecutar(
            () => this.api.post(
                `encargado/mantenimiento/${e.idEspacio}${finalizar ? '/finalizar' : ''}`,
                { motivo }
            ),
            finalizar
                ? 'Mantenimiento finalizado.'
                : 'Espacio en mantenimiento.'
        );
    }
    // actualizar el estado de una incidencia
    async resolver(r: any, estado: 'EN_PROCESO' | 'RESUELTA') {
        // solicitar las observaciones o la solucion de la incidencia
        const resolucion = prompt(
            estado === 'RESUELTA'
                ? 'Describe la solución:'
                : 'Observaciones de la atención:',
            r.resolucion ?? ''
        );
        // validar la informacion ingresada
        if (
            resolucion === null ||
            (estado === 'RESUELTA' && !resolucion.trim())
        ) {
            return;
        }
        // enviar la actualizacion de la incidencia a la api
        await this.ejecutar(
            () => this.api.put(
                `encargado/reportes/${r.idEspacio}/${r.idReporte}`,
                {
                    estado,
                    resolucion
                }
            ),
            'Incidencia actualizada.'
        );
    }
    // cerrar la sesion del encargado
    async salir() {
        try {
            await this.api.salir();
        } catch (e) {
            this.error = this.api.error(e);
            this.cdr.markForCheck();
        }
    }
}