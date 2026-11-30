export type TipoOcupacion = 'ordinario' | 'extraordinario' | 'bloqueo' | 'reserva';
export interface Ocupacion {
  id: string; tipo: TipoOcupacion; etiqueta: string; espacio: string;
  fecha: string; horaInicio: string; horaFin: string; detalle: string;
}
export const coloresOcupacion: Record<TipoOcupacion, string> = {
  ordinario: '#245b9e', extraordinario: '#800d2b', bloqueo: '#a5261b', reserva: '#52616d'
};
const dias = ['domingo', 'lunes', 'martes', 'miercoles', 'jueves', 'viernes', 'sabado'];
function normalizar(valor: unknown): string {
  return String(valor ?? '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').trim().toLowerCase();
}
export function fechaLocal(d: Date): string {
  return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;
}
export function construirOcupacion(datos: {espacios: any[]; horarios: any[]; bloqueos: any[]},
  solicitudes: any[], inicio: string, fin: string, filtroEspacio: number): Ocupacion[] {
  if (!inicio || !fin || inicio >= fin) return [];
  const espacios = new Map<number,string>(datos.espacios.map(e => [e.idEspacio,e.nombreEspacio]));
  const permitido = (id: number) => espacios.has(id) && (!filtroEspacio || id === filtroEspacio);
  const dentro = (fecha: string) => fecha >= inicio && fecha < fin;
  const lista: Ocupacion[] = [];
  for (const h of datos.horarios) {
    if (!permitido(h.idEspacio)) continue;
    const desde = inicio > h.fechaInicioVigencia ? inicio : h.fechaInicioVigencia;
    // La vigencia final es inclusiva; el final del calendario es exclusivo.
    for (const d = new Date(desde+'T12:00:00'); fechaLocal(d) < fin && fechaLocal(d) <= h.fechaFinVigencia; d.setDate(d.getDate()+1)) {
      if (dias[d.getDay()] !== normalizar(h.diaSemana)) continue;
      const fecha = fechaLocal(d);
      lista.push({id:`h-${h.idHorario}-${fecha}`,tipo:'ordinario',etiqueta:'Horario ordinario',espacio:espacios.get(h.idEspacio)!,fecha,horaInicio:h.horaInicio,horaFin:h.horaFinalizacion,detalle:`Grupo ${h.idGrupo}`});
    }
  }
  for (const s of solicitudes) {
    if (normalizar(s.estado) !== 'aprobada' || !permitido(s.idEspacio) || !dentro(s.fecha)) continue;
    const clase = normalizar(s.tipoSolicitud);
    const tipo: TipoOcupacion = clase === 'extraordinaria' ? 'extraordinario' : 'reserva';
    const etiqueta = tipo === 'extraordinario' ? 'Reserva extraordinaria' : 'Reserva histórica (tipo anterior o sin tipo)';
    lista.push({id:`r-${s.id}`,tipo,etiqueta,espacio:espacios.get(s.idEspacio)!,fecha:s.fecha,horaInicio:s.horaInicio,horaFin:s.horaFin,detalle:[s.asignatura,s.docente,s.motivo ? 'Motivo: '+s.motivo : '', s.justificacion ? 'Justificación: '+s.justificacion : (tipo==='extraordinario' ? 'Justificación no registrada' : '')].filter(Boolean).join(' · ')});
  }
  for (const b of datos.bloqueos) {
    if (!permitido(b.idEspacio) || !dentro(b.fecha)) continue;
    lista.push({id:`b-${b.idBloqueo}`,tipo:'bloqueo',etiqueta:'Bloqueo temporal',espacio:espacios.get(b.idEspacio)!,fecha:b.fecha,horaInicio:b.horaInicio,horaFin:b.horaFin,detalle:b.motivo});
  }
  return lista.sort((a,b) => (a.fecha+a.horaInicio).localeCompare(b.fecha+b.horaInicio) || a.espacio.localeCompare(b.espacio));
}
