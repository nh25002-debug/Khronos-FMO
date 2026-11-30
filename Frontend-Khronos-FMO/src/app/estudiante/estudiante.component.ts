import { Component, inject, ChangeDetectorRef, OnInit } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { ApiService } from '../api.service';
type Vista = 'inicio' | 'solicitudes' | 'reservas' | 'horarios' | 'espacios' | 'notificaciones' | 'calendario';
@Component({
  selector: 'app-estudiante',
  standalone: true,
  imports: [FormsModule],
  templateUrl: './estudiante.component.html',
  styleUrl: './estudiante.component.css'
})
export class EstudianteComponent implements OnInit {
  private api = inject(ApiService);
  private cdr = inject(ChangeDetectorRef);
  vista: Vista = 'inicio';
  datos: any = {
    estudiante: {},
    puedeReservar: false,
    grupos: [],
    horarios: [],
    reservas: [],
    espacios: [],
    motivos: []
  };
  solicitudes: any[] = [];
  notificaciones: any[] = [];
  error = '';
  mensaje = '';
  ocupado = false;
  // opciones del menu lateral
  menu: { id: Vista; titulo: string; icono: string }[] = [
    { id: 'inicio', titulo: 'Inicio', icono: 'hogar.png' },
    { id: 'solicitudes', titulo: 'Solicitar reserva', icono: 'sugerencia.png' },
    { id: 'reservas', titulo: 'Mis reservas', icono: 'reserva_blanca.png' },
    { id: 'horarios', titulo: 'Horarios y reservas de grupo', icono: 'dias-del-calendario.png' },
    { id: 'calendario', titulo: 'Ocupación de espacios', icono: 'dias-del-calendario.png' },
    { id: 'espacios', titulo: 'Espacios académicos', icono: 'lab.png' },
    { id: 'notificaciones', titulo: 'Notificaciones', icono: 'reporte.png' }
  ];
  fechaConsulta = '';
  eventosConsulta: any[] = [];
  recursosCatalogo: any[] = [];
  formulario = this.nuevo();
  // consultar la ocupacion de los espacios
  async consultarOcupacion() {
    if (!this.fechaConsulta) return;
    try {
      this.eventosConsulta = await this.api.get<any[]>(
        'consultas/calendario?desde=' + this.fechaConsulta +
        '&hasta=' + this.fechaConsulta
      );
    } catch (e) {
      this.error = this.api.error(e);
    } finally {
      this.cdr.markForCheck();
    }
  }
  // obtener los recursos de un espacio
  recursosDe(id: number) {
    return this.recursosCatalogo.filter(r => r.idEspacio === id);
  }
  // obtener los espacios de ingenieria industrial
  get espaciosIndustriales() {
    return this.datos.espacios.filter((e: any) => e.industrial);
  }
  // comprobar los recursos faltantes
  get faltantes() {
    return this.formulario.recursosRequeridos
      .split(',')
      .map(x => x.trim())
      .filter(x =>
        x && !this.recursosCatalogo.some(r =>
          r.idEspacio === this.formulario.idEspacio &&
          String(r.nombre).toLowerCase() === x.toLowerCase()
        )
      );
  }
  // inicializar el formulario
  nuevo() {
    return {
      id: 0,
      idGrupo: 0,
      idEspacio: 0,
      idMotivo: 0,
      fecha: '',
      horaInicio: '07:00',
      horaFin: '08:00',
      tipoSolicitud: 'Extraordinaria',
      justificacion: '',
      recursosRequeridos: ''
    };
  }
  // obtener el titulo de la vista actual
  get titulo() {
    return this.menu.find(x => x.id === this.vista)?.titulo ?? 'Inicio';
  }
  // contar las notificaciones no leidas
  get noLeidas() {
    return this.notificaciones.filter(n => !n.fechaLectura).length;
  }
  // contar las solicitudes pendientes
  get pendientes() {
    return this.solicitudes.filter(s => s.estado === 'pendiente').length;
  }
  // contar las solicitudes aprobadas
  get aprobadas() {
    return this.solicitudes.filter(s => s.estado === 'aprobada').length;
  }
  // buscar el grupo seleccionado
  grupo(id: number) {
    return this.datos.grupos.find((g: any) => g.idGrupo === id);
  }
  // cargar los datos al iniciar el componente
  ngOnInit() {
    void this.cargar();
  }
  // cambiar la vista del panel
  cambiar(v: Vista) {
    this.vista = v;
    this.error = '';
    this.mensaje = '';
    void this.cargar();
  }
  // obtener los datos desde el backend
  private async leer() {
    const [d, s, n, rc] = await Promise.all([
      this.api.get('estudiante'),
      this.api.get<any[]>('solicitudes'),
      this.api.get<any[]>('notificaciones'),
      this.api.get<any[]>('consultas/recursos-espacio')
    ]);
    this.recursosCatalogo = rc;
    this.datos = d;
    this.solicitudes = s;
    this.notificaciones = n;
  }
  // cargar la informacion del estudiante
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
  // ejecutar las operaciones del estudiante
  private async ejecutar(fn: () => Promise<unknown>, msg: string) {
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
  // guardar una solicitud de reserva
  async guardar() {
    const d = this.formulario;
    const g = this.grupo(d.idGrupo);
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
    const body = {
      idGrupo: d.idGrupo,
      idEspacio: d.idEspacio,
      idMotivo: d.idMotivo,
      fecha: d.fecha,
      horaInicio: d.horaInicio.slice(0, 5) + ':00',
      horaFin: d.horaFin.slice(0, 5) + ':00',
      codigoAsignatura: g.codigoAsignatura,
      tipoSolicitud: 'Extraordinaria',
      recursosRequeridos: d.recursosRequeridos,
      justificacion: d.justificacion.trim()
    };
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
  // editar una solicitud existente
  editar(s: any) {
    this.formulario = {
      id: s.id,
      idGrupo: s.idGrupo,
      idEspacio: s.idEspacio,
      idMotivo: s.idMotivo ?? 0,
      fecha: s.fecha,
      horaInicio: s.horaInicio.slice(0, 5),
      horaFin: s.horaFin.slice(0, 5),
      tipoSolicitud: 'Extraordinaria',
      justificacion: s.justificacion ?? '',
      recursosRequeridos: s.recursosRequeridos ?? ''
    };
    this.vista = 'solicitudes';
    this.error = '';
    this.mensaje = '';
  }
  // consultar el historial de una solicitud
  async verHistorial(id: number) {
    try {
      const h = await this.api.get<any[]>(
        'solicitudes/' + id + '/historial'
      );
      alert(
        h.map(x =>
          `${x.fechaHora} · ${x.modificacion} · ${x.carnetUsuario}`
        ).join('\n') || 'Sin eventos'
      );
    } catch (e) {
      this.error = this.api.error(e);
      this.cdr.markForCheck();
    }
  }
  // cancelar una reserva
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