# Integración con Angular (referencia, no cambios en frontend)

En app.config.ts agregar `provideHttpClient()` a providers. Crear un servicio, por ejemplo `src/app/services/khronos-api.service.ts`:

```ts
import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
@Injectable({ providedIn: 'root' })
export class KhronosApiService {
  private http = inject(HttpClient);
  private base = 'http://localhost:5080/api';
  private opts = { withCredentials: true };
  login(carnet: string, contrasena: string) {
    return this.http.post(`${this.base}/auth/login`, { carnet, contrasena }, this.opts);
  }
  listar<T>(ruta: string) { return this.http.get<T>(`${this.base}/${ruta}`, this.opts); }
  crear<T>(ruta: string, datos: unknown) { return this.http.post<T>(`${this.base}/${ruta}`, datos, this.opts); }
  actualizar<T>(ruta: string, datos: unknown) { return this.http.put<T>(`${this.base}/${ruta}`, datos, this.opts); }
  eliminar(ruta: string) { return this.http.delete(`${this.base}/${ruta}`, this.opts); }
}
```

- LoginComponent: enlazar submit con `login`; usar respuesta rol para navegar; usar `/auth/me` para verificar sesión y guards de Angular. La API siempre verifica autorización independientemente de los guards.
- DocentesComponent: reemplazar `pendienteApi` por llamadas a los endpoints; cargar tipos y espacios, convertir id numérico a string para el filtro actual (`tipoId` es enum string). Cargar asignaturas, motivos y grupos propios. Añadir select de grupo: la BD exige `idGrupo` y `codigoAsignatura`; cantidad se obtiene de matrícula, no de un número arbitrario. El campo equipo del formulario no existe en tabla solicitud; no se almacena hasta acordar requisito y diseño.
- Reserva: enviar `fecha`, `horaInicio`, `horaFin`, `idEspacio`, `idMotivo`, `idGrupo`, `codigoAsignatura`. Los formatos son `YYYY-MM-DD`, `HH:mm:ss`. No enviar estado ni carnet desde el cliente.
- Reporte: enviar `idEspacio`, `descripcion` y opcional `evidencia` (referencia de archivo, máximo 255 caracteres). La BD no tiene campos separados para momento, código de inventario o estado de equipo: se pueden incorporar a descripción con decisión explícita del equipo. No se implementó almacenamiento de archivos adjuntos ni multipart.
- Excel: la vista previa original obtiene carnet/nombre/correo. Completar apellido y codigoCarrera antes de enviar el arreglo JSON a `/grupos/{id}/estudiantes`. No se recibe el Excel directamente; Angular ya usa XLSX.
- Calendario: pedir `/consultas/calendario?desde=...&hasta=...`; pasar eventos a FullCalendar. Los horarios ordinarios se consultan aparte en `/horarios` (no se expanden automáticamente a eventos recurrentes).
- AdministradorComponent: cargar `/solicitudes` y usar `/solicitudes/{id}/decision`; recargar al completar la petición, no cambiar estado local antes del éxito. El DTO no devuelve equipo porque no existe ese dato en solicitud.
- Los nombres y rutas son un contrato nuevo porque no hay servicio API en el frontend original. Adaptar la interfaz de cada vista, mostrar estados de carga, mensajes para 400/401/403/409/500 y actualizar listas tras las operaciones.
