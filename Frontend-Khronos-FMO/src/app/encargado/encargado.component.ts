import { Component, inject, OnInit, OnDestroy, ViewChild, ElementRef, ChangeDetectorRef } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Calendar } from '@fullcalendar/core';
import timeGridPlugin from '@fullcalendar/timegrid';
import esLocale from '@fullcalendar/core/locales/es';
import { ApiService } from '../api.service';
import { construirOcupacion, coloresOcupacion, fechaLocal, TipoOcupacion } from './ocupacion-calendario';
type Vista = 'inicio' | 'solicitudes' | 'laboratorios' | 'calendario' | 'disponibilidad' | 'bloqueos' | 'mantenimiento' | 'recursos' | 'reportes' | 'historial' | 'horarios' | 'uso';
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
@Component({ selector: 'app-encargado', standalone: true, imports: [FormsModule], templateUrl: './encargado.component.html', styleUrl: './encargado.component.css' })
export class EncargadoComponent implements OnInit, OnDestroy {
  // inyectar los servicios del componente
  private api = inject(ApiService);
  private cdr = inject(ChangeDetectorRef);
  // opciones del menu lateral
  menu: {
    id: Vista;
    titulo: string;
    icono: string;
  }[] = [
    { id: 'inicio', titulo: 'Inicio', icono: 'hogar.png' },
    { id: 'solicitudes', titulo: 'Solicitudes', icono: 'sugerencia.png' },
    { id: 'laboratorios', titulo: 'Mis espacios académicos', icono: 'dispositivos.png' },
    { id: 'calendario', titulo: 'Calendario', icono: 'dias-del-calendario.png' },
    { id: 'uso', titulo: 'Reporte por período', icono: 'reporte.png' },
    { id: 'horarios', titulo: 'Horarios ordinarios', icono: 'dias-del-calendario.png' },
    { id: 'disponibilidad', titulo: 'Disponibilidad', icono: 'reloj-tres.png' },
    { id: 'bloqueos', titulo: 'Bloqueos temporales', icono: 'calendario-reloj.png' },
    { id: 'mantenimiento', titulo: 'Mantenimiento', icono: 'laboratorios.png' },
    { id: 'recursos', titulo: 'Recursos', icono: 'computadora (1).png' },
    { id: 'reportes', titulo: 'Incidencias', icono: 'reporte.png' },
    { id: 'historial', titulo: 'Historial de reservas', icono: 'reloj-historial.png' }
  ];
  // estado inicial del panel
  vista: Vista = 'inicio';
  datos: Panel = { espacios: [], disponibilidad: [], bloqueos: [], recursos: [], catalogo: [], reportes: [], historial: [], horarios: [] };
  solicitudes: any[] = [];
  error = '';
  mensaje = '';
  ocupado = false;
  filtro = 'todas';
  espacio = 0;
  fecha = '';
  // formulario de disponibilidad
  disponibilidad = { id: 0, idEspacio: 0, horario: '', estado: 'Disponible' };
  // formulario de recursos
  recurso = { idEspacio: 0, idRecurso: 0, cantidad: 1 };
  // formulario de bloqueo temporal
  bloqueo = { idEspacio: 0, fecha: '', horaInicio: '07:00', horaFin: '08:00', motivo: '' };
  // filtros del reporte por periodo
  desdeUso = '';
  hastaUso = '';
  uso: any[] = [];
  // consultar las aprobaciones por periodo
  async consultarUso() {
    if (!this.desdeUso || !this.hastaUso || this.desdeUso > this.hastaUso) {
      this.error = 'Seleccione un período válido.';
      return;
    }
    try {
      this.uso = await this.api.get<any[]>('encargado/uso?desde=' + this.desdeUso + '&hasta=' + this.hastaUso);
      this.error = '';
    }
    catch (e) {
      this.error = this.api.error(e);
    }
    finally {
      this.cdr.markForCheck();
    }
  }
  // grupos disponibles para horarios
  gruposHorario: any[] = [];
  diasHorario = ['Lunes', 'Martes', 'Miercoles', 'Jueves', 'Viernes', 'Sabado'];
  horario = this.nuevoHorario();
  // inicializar el formulario de horarios
  nuevoHorario() {
    return { idHorario: 0, idEspacio: 0, idGrupo: 0, diaSemana: 'Lunes', horaInicio: '07:00', horaFinalizacion: '08:00', fechaInicioVigencia: '', fechaFinVigencia: '' };
  }
  // cargar el horario seleccionado
  editarHorario(h: any) {
    this.horario = { ...h, horaInicio: h.horaInicio.slice(0, 5), horaFinalizacion: h.horaFinalizacion.slice(0, 5) };
  }
  // validar y guardar el horario ordinario
  async guardarHorario() {
    const { idHorario, ...h } = this.horario;
    if (!h.idEspacio || !h.idGrupo || !h.fechaInicioVigencia || !h.fechaFinVigencia || h.fechaFinVigencia < h.fechaInicioVigencia || h.horaInicio >= h.horaFinalizacion) {
      this.error = 'Revise espacio, grupo, fechas y horas.';
      return;
    }
    const body = { ...h, horaInicio: h.horaInicio.slice(0, 5) + ':00', horaFinalizacion: h.horaFinalizacion.slice(0, 5) + ':00' };
    await this.ejecutar(async () => {
      if (idHorario)
        await this.api.put('horarios/' + idHorario, body);
      else
        await this.api.post('horarios', body);
      this.horario = this.nuevoHorario();
    }, 'Horario guardado.');
  }
  // eliminar un horario ordinario
  async quitarHorario(id: number) {
    if (confirm('¿Eliminar horario ordinario?'))
      await this.ejecutar(() => this.api.delete('horarios/' + id), 'Horario eliminado.');
  }
  // instancia del calendario
  private calendario: Calendar | null = null;
  private inicioVisible = '';
  private finVisible = '';
  tipoOcupacion: TipoOcupacion | 'todos' = 'todos';
  readonly coloresOcupacion = coloresOcupacion;
  // filtrar los eventos de ocupacion
  private ocupacion(inicio: string, fin: string) {
    return construirOcupacion(this.datos, this.solicitudes, inicio, fin, this.espacio).filter(e => this.tipoOcupacion === 'todos' || e.tipo === this.tipoOcupacion);
  }
  // crear el calendario semanal al mostrar la vista
  @ViewChild('contenedorCalendario')
  set contenedorCalendario(ref: ElementRef<HTMLElement> | undefined) {
    this.calendario?.destroy();
    this.calendario = null;
    if (!ref)
      return;
    this.calendario = new Calendar(ref.nativeElement, {
      plugins: [timeGridPlugin], initialView: 'timeGridWeek', locale: esLocale, firstDay: 1, timeZone: 'local',
      slotMinTime: '06:00:00', slotMaxTime: '22:00:00', scrollTime: '06:00:00', height: 680,
      editable: false, selectable: false, displayEventEnd: true, slotEventOverlap: false,
      headerToolbar: { left: 'title', center: '', right: 'prev,next today' }, eventTimeFormat: { hour: '2-digit', minute: '2-digit', hour12: false },
      datesSet: info => {
        this.inicioVisible = fechaLocal(info.start);
        this.finVisible = fechaLocal(info.end);
        this.cdr.markForCheck();
      },
      events: (info, success) => success(this.ocupacion(fechaLocal(info.start), fechaLocal(info.end)).map(e => ({
        id: e.id, title: `${e.etiqueta} · ${e.espacio}${e.detalle ? ' · ' + e.detalle : ''}`, start: e.fecha + 'T' + e.horaInicio, end: e.fecha + 'T' + e.horaFin,
        backgroundColor: coloresOcupacion[e.tipo], borderColor: coloresOcupacion[e.tipo], textColor: '#fff'
      }))),
      eventDidMount: info => {
        info.el.title = info.event.title;
      },
      eventClick: info => {
        alert(info.event.title);
      }
    });
    this.calendario.render();
  }
  // liberar la instancia del calendario
  ngOnDestroy() {
    this.calendario?.destroy();
  }
  // actualizar los eventos del calendario
  actualizarCalendario() {
    this.calendario?.refetchEvents();
  }
  // navegar a la fecha seleccionada
  irAFecha() {
    if (this.fecha)
      this.calendario?.gotoDate(this.fecha);
  }
  // obtener el titulo de la vista
  get titulo() {
    return this.menu.find(x => x.id === this.vista)?.titulo ?? 'Inicio';
  }
  // contar las solicitudes pendientes
  get pendientes() {
    return this.solicitudes.filter(x => x.estado === 'pendiente').length;
  }
  // contar las solicitudes aprobadas
  get aprobadas() {
    return this.solicitudes.filter(x => x.estado === 'aprobada').length;
  }
  // filtrar las solicitudes por estado y espacio
  get filtradas() {
    return this.solicitudes.filter(x => (this.filtro === 'todas' || x.estado === this.filtro) && (!this.espacio || x.idEspacio === this.espacio));
  }
  // obtener los eventos de la semana visible
  get eventos() {
    return this.ocupacion(this.inicioVisible, this.finVisible);
  }
  // buscar el nombre del espacio
  nombre(id: number) {
    return this.datos.espacios.find(x => x.idEspacio === id)?.nombreEspacio ?? ('Espacio ' + id);
  }
  // formatear el estado para mostrarlo
  etiqueta(estado: unknown) {
    return String(estado ?? 'Sin estado').replaceAll('_', ' ');
  }
  // cargar los datos al iniciar
  ngOnInit() {
    void this.cargar();
  }
  // cambiar la vista y reiniciar los filtros
  cambiar(v: Vista) {
    this.vista = v;
    this.error = '';
    this.mensaje = '';
    this.espacio = 0;
  }
  // consultar los datos desde la api
  private async leer() {
    const [datos, solicitudes, grupos] = await Promise.all([this.api.get<Panel>('encargado'), this.api.get<any[]>('solicitudes'), this.api.get<any[]>('horarios/grupos')]);
    this.gruposHorario = grupos;
    this.datos = datos;
    this.solicitudes = solicitudes;
    this.actualizarCalendario();
  }
  // actualizar los datos del panel
  async cargar() {
    if (this.ocupado)
      return;
    this.ocupado = true;
    this.error = '';
    try {
      await this.leer();
    }
    catch (e) {
      this.error = this.api.error(e);
    }
    finally {
      this.ocupado = false;
      this.cdr.markForCheck();
    }
  }
  // ejecutar una operacion y actualizar la vista
  private async ejecutar(accion: () => Promise<unknown>, mensaje: string) {
    if (this.ocupado)
      return;
    this.ocupado = true;
    this.error = '';
    this.mensaje = '';
    try {
      await accion();
      this.mensaje = mensaje;
      try {
        await this.leer();
      }
      catch (e) {
        this.error = 'Cambio guardado; no se pudo actualizar la vista: ' + this.api.error(e);
      }
    }
    catch (e) {
      this.error = this.api.error(e);
    }
    finally {
      this.ocupado = false;
      this.cdr.markForCheck();
    }
  }
  // aprobar o rechazar una solicitud
  async decidir(id: number, estado: 'APROBADA' | 'RECHAZADA') {
    if (this.ocupado)
      return;
    let motivo: string | null = null;
    if (estado === 'RECHAZADA') {
      motivo = prompt('Motivo del rechazo:');
      if (!motivo?.trim())
        return;
    }
    else if (!confirm('¿Aprobar esta reserva?'))
      return;
    await this.ejecutar(() => this.api.put('solicitudes/' + id + '/decision', { estado, motivoRechazo: motivo }), 'Solicitud actualizada.');
  }
  // cargar la disponibilidad seleccionada
  editarDisponibilidad(d: any) {
    this.disponibilidad = { id: d.idDisponibilidad, idEspacio: d.idEspacio, horario: d.horario ?? '', estado: d.estado };
  }
  // reiniciar el formulario de disponibilidad
  limpiarDisponibilidad() {
    this.disponibilidad = { id: 0, idEspacio: 0, horario: '', estado: 'Disponible' };
  }
  // registrar o actualizar la disponibilidad
  async guardarDisponibilidad() {
    const { id, ...d } = this.disponibilidad;
    if (!d.idEspacio || !d.horario.trim())
      return;
    await this.ejecutar(async () => {
      if (id)
        await this.api.put('encargado/disponibilidad/' + id, d);
      else
        await this.api.post('encargado/disponibilidad', d);
      this.limpiarDisponibilidad();
    }, 'Disponibilidad guardada.');
  }
  // validar y guardar la cantidad del recurso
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
  // cargar el recurso seleccionado
  editarRecurso(r: any) {
    this.recurso = { idEspacio: r.idEspacio, idRecurso: r.idRecurso, cantidad: r.cantidad ?? 1 };
  }
  // validar y registrar el bloqueo temporal
  async guardarBloqueo() {
    const d = { ...this.bloqueo };
    if (!d.idEspacio || !d.fecha || !d.horaInicio || !d.horaFin || !d.motivo.trim())
      return;
    if (d.horaInicio >= d.horaFin) {
      this.error = 'La hora final debe ser posterior a la inicial.';
      return;
    }
    await this.ejecutar(async () => {
      await this.api.post('encargado/bloqueos', { ...d, horaInicio: d.horaInicio.length === 5 ? d.horaInicio + ':00' : d.horaInicio, horaFin: d.horaFin.length === 5 ? d.horaFin + ':00' : d.horaFin });
      this.bloqueo = { idEspacio: 0, fecha: '', horaInicio: '07:00', horaFin: '08:00', motivo: '' };
    }, 'Bloqueo registrado.');
  }
  // eliminar un registro del espacio
  async quitar(tipo: 'bloqueos' | 'recursos' | 'disponibilidad', espacio: number, id: number) {
    if (!confirm('¿Eliminar este registro?'))
      return;
    await this.ejecutar(() => this.api.delete(`encargado/${tipo}/${espacio}/${id}`), 'Registro eliminado.');
  }
  // iniciar o finalizar el mantenimiento
  async mantenimiento(e: any) {
    const finalizar = e.estado === 'En_mantenimiento';
    const motivo = prompt(finalizar ? 'Motivo de finalización del mantenimiento:' : 'Motivo del mantenimiento:');
    if (!motivo?.trim())
      return;
    await this.ejecutar(() => this.api.post(`encargado/mantenimiento/${e.idEspacio}${finalizar ? '/finalizar' : ''}`, { motivo }), finalizar ? 'Mantenimiento finalizado.' : 'Espacio en mantenimiento.');
  }
  // actualizar el estado de una incidencia
  async resolver(r: any, estado: 'EN_PROCESO' | 'RESUELTA') {
    const resolucion = prompt(estado === 'RESUELTA' ? 'Describe la solución:' : 'Observaciones de la atención:', r.resolucion ?? '');
    if (resolucion === null || (estado === 'RESUELTA' && !resolucion.trim()))
      return;
    await this.ejecutar(() => this.api.put(`encargado/reportes/${r.idEspacio}/${r.idReporte}`, { estado, resolucion }), 'Incidencia actualizada.');
  }
  // cerrar la sesion del encargado
  async salir() {
    try {
      await this.api.salir();
    }
    catch (e) {
      this.error = this.api.error(e);
      this.cdr.markForCheck();
    }
  }
}
