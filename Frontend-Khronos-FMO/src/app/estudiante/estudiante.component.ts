import { Component, inject, ChangeDetectorRef, OnInit } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { ApiService } from '../api.service';
// vistas disponibles del panel estudiante
type Vista = 'inicio' | 'solicitudes' | 'reservas' | 'horarios' | 'espacios' | 'notificaciones';
// configuracion del componente estudiante
@Component({
    selector: 'app-estudiante',
    standalone: true,
    imports: [FormsModule],
    templateUrl: './estudiante.component.html',
    styleUrl: './estudiante.component.css'
})
export class EstudianteComponent implements OnInit {
    // servicios utilizados por el componente
    private api = inject(ApiService);
    private cdr = inject(ChangeDetectorRef);
    // vista inicial del panel
    vista: Vista = 'inicio';
    // informacion general del estudiante
    datos: any = {
        estudiante: {},
        puedeReservar: false,
        grupos: [],
        horarios: [],
        reservas: [],
        espacios: [],
        motivos: []
    };
    // almacenamiento de solicitudes y notificaciones
    solicitudes: any[] = [];
    notificaciones: any[] = [];
    // mensajes y estado de las operaciones
    error = '';
    mensaje = '';
    ocupado = false;
    // opciones del menu lateral
    menu: { id: Vista; titulo: string; icono: string }[] = [
        {
            id: 'inicio',
            titulo: 'Inicio',
            icono: 'hogar.png'
        },
        {
            id: 'solicitudes',
            titulo: 'Solicitar reserva',
            icono: 'sugerencia.png'
        },
        {
            id: 'reservas',
            titulo: 'Mis reservas',
            icono: 'reserva_blanca.png'
        },
        {
            id: 'horarios',
            titulo: 'Horarios y reservas de grupo',
            icono: 'dias-del-calendario.png'
        },
        {
            id: 'espacios',
            titulo: 'Espacios académicos',
            icono: 'lab.png'
        },
        {
            id: 'notificaciones',
            titulo: 'Notificaciones',
            icono: 'reporte.png'
        }
    ];
    // inicializar el formulario de solicitudes
    formulario = this.nuevo();
    // establecer los valores iniciales del formulario
    nuevo() {
        return {
            id: 0,
            idGrupo: 0,
            idEspacio: 0,
            idMotivo: 0,
            fecha: '',
            horaInicio: '07:00',
            horaFin: '08:00',
            tipoSolicitud: 'Ordinaria',
            justificacion: ''
        };
    }
    // obtener el titulo de la vista seleccionada
    get titulo() {
        return this.menu.find(x => x.id === this.vista)?.titulo ?? 'Inicio';
    }
    // obtener la cantidad de notificaciones sin leer
    get noLeidas() {
        return this.notificaciones.filter(n => !n.fechaLectura).length;
    }
    // obtener la cantidad de solicitudes pendientes
    get pendientes() {
        return this.solicitudes.filter(s => s.estado === 'pendiente').length;
    }
    // obtener la cantidad de solicitudes aprobadas
    get aprobadas() {
        return this.solicitudes.filter(s => s.estado === 'aprobada').length;
    }
    // buscar un grupo por su identificador
    grupo(id: number) {
        return this.datos.grupos.find((g: any) => g.idGrupo === id);
    }
    // cargar la informacion al iniciar el componente
    ngOnInit() {
        void this.cargar();
    }
    // cambiar la vista del panel estudiante
    cambiar(v: Vista) {
        this.vista = v;
        this.error = '';
        this.mensaje = '';
        void this.cargar();
    }
    // consultar la informacion desde la api
    private async leer() {
        const [d, s, n] = await Promise.all([
            this.api.get('estudiante'),
            this.api.get<any[]>('solicitudes'),
            this.api.get<any[]>('notificaciones')
        ]);
        this.datos = d;
        this.solicitudes = s;
        this.notificaciones = n;
    }
    // cargar y actualizar la informacion del panel
    async cargar() {
        if (this.ocupado) return;
        this.ocupado = true;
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
        fn: () => Promise<unknown>,
        msg: string
    ) {
        if (this.ocupado) return;
        this.ocupado = true;
        this.error = '';
        this.mensaje = '';
        try {
            await fn();
            this.mensaje = msg;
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
    // registrar o modificar una solicitud de reserva
    async guardar() {
        const d = this.formulario;
        const g = this.grupo(d.idGrupo);
        // validar los datos ingresados
        if (
            !g ||
            !d.idEspacio ||
            !d.idMotivo ||
            !d.fecha ||
            !d.justificacion.trim() ||
            d.horaFin <= d.horaInicio
        ) {
            this.error = 'Complete los datos y verifique el horario.';
            return;
        }
        // preparar los datos de la solicitud
        const body = {
            idGrupo: d.idGrupo,
            idEspacio: d.idEspacio,
            idMotivo: d.idMotivo,
            fecha: d.fecha,
            horaInicio: d.horaInicio.slice(0, 5) + ':00',
            horaFin: d.horaFin.slice(0, 5) + ':00',
            codigoAsignatura: g.codigoAsignatura,
            tipoSolicitud: d.tipoSolicitud,
            justificacion: d.justificacion.trim()
        };
        // enviar la solicitud a la api
        await this.ejecutar(async () => {
            if (d.id) {
                await this.api.put('estudiante/solicitudes/' + d.id, body);
            } else {
                await this.api.post('estudiante/solicitudes', body);
            }
            this.formulario = this.nuevo();
            this.vista = 'reservas';
        }, 'Solicitud guardada.');
    }
    // cargar los datos de una solicitud para editarla
    editar(s: any) {
        this.formulario = {
            id: s.id,
            idGrupo: s.idGrupo,
            idEspacio: s.idEspacio,
            idMotivo: s.idMotivo ?? 0,
            fecha: s.fecha,
            horaInicio: s.horaInicio.slice(0, 5),
            horaFin: s.horaFin.slice(0, 5),
            tipoSolicitud: s.tipoSolicitud ?? 'Ordinaria',
            justificacion: s.justificacion ?? ''
        };
        this.vista = 'solicitudes';
        this.error = '';
        this.mensaje = '';
    }
    // cancelar una solicitud de reserva
    async cancelar(id: number) {
        if (confirm('¿Cancelar esta reserva?')) {
            await this.ejecutar(
                () => this.api.put('solicitudes/' + id + '/cancelar', {}),
                'Reserva cancelada.'
            );
        }
    }
    // marcar una notificacion como leida
    async leerNotificacion(id: number) {
        await this.ejecutar(
            () => this.api.put('notificaciones/' + id + '/leer', {}),
            'Notificación marcada como leída.'
        );
    }
    // cerrar la sesion del estudiante
    async salir() {
        try {
            await this.api.salir();
        } catch (e) {
            this.error = this.api.error(e);
            this.cdr.markForCheck();
        }
    }
}
