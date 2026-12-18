%dw 2.0
/**
 * Validaciones de negocio I-07.op1 (seccion 5.2 y 7.1) sobre el request de creacion.
 * Devuelve la lista de errores (0..N); el orquestador corta con APP:VALIDATION si no esta vacia.
 * Catálogos desde properties: jira.allowedProjects, jira.allowedIssueTypes,
 * jira.catalogo.clienteAfectado, jira.catalogo.tipoMitigante (formato "valor:id,valor:id").
 */
import * from dwl::Common
output application/java
var req = vars.incidenteRequest default {}
var allowedProjects = (p('jira.allowedProjects') default "") splitBy "," map trim($)
var allowedIssueTypes = (p('jira.allowedIssueTypes') default "") splitBy "," map trim($)
var catalogoCliente = ((p('jira.catalogo.clienteAfectado') default "") splitBy "," map trim($)) map ((splitBy($, ":"))[0])
var catalogoMitigante = ((p('jira.catalogo.tipoMitigante') default "") splitBy "," map trim($)) map ((splitBy($, ":"))[0])
var resumen = (req.resumen default "") as String
var fechaIni = req.fechaOcurrenciaIni
var fechaFin = req.fechaOcurrenciaFin
---
(
    // Campos obligatorios (I-07 4.3.2: card. 1:1)
    [
        { campo: "numeroCaso", valor: req.numeroCaso },
        { campo: "proyectoJira", valor: req.proyectoJira },
        { campo: "tipoTicket", valor: req.tipoTicket },
        { campo: "resumen", valor: req.resumen },
        { campo: "descripcion", valor: req.descripcion },
        { campo: "servicioAfectado.nivel1", valor: (req.servicioAfectado default {}).nivel1 },
        { campo: "impactos", valor: req.impactos },
        { campo: "clienteAfectado", valor: req.clienteAfectado },
        { campo: "tipoMitigante", valor: req.tipoMitigante },
        { campo: "fechaOcurrenciaIni", valor: fechaIni },
        { campo: "fechaOcurrenciaFin", valor: fechaFin }
    ]
    filter (isEmpty(($.valor default "") as String))
    map errorInfo(400, "BAD_REQUEST", "Falta un dato obligatorio.", "El campo " ++ $.campo ++ " es obligatorio.", $.campo)
)
++ (
    // resumen: una sola linea, max 255 caracteres
    if (sizeOf(resumen) > (p('jira.maxSummaryLength') default "255") as Number)
        [errorInfo(422, "VALUE_NOT_ALLOWED", "Valor no permitido.", "El campo resumen admite un maximo de " ++ p('jira.maxSummaryLength') ++ " caracteres.", "resumen")]
    else []
)
++ (
    // proyectoJira en lista permitida
    if (not (allowedProjects contains (req.proyectoJira default "")))
        [errorInfo(422, "VALUE_NOT_ALLOWED", "Valor no permitido.", "El proyecto indicado no esta permitido.", "proyectoJira")]
    else []
)
++ (
    // tipoTicket permitido para el proyecto
    if (not (allowedIssueTypes contains (req.tipoTicket default "")))
        [errorInfo(422, "VALUE_NOT_ALLOWED", "Valor no permitido.", "El tipo de ticket no esta permitido para el proyecto.", "tipoTicket")]
    else []
)
++ (
    // clienteAfectado en catalogo
    if (not (catalogoCliente contains (req.clienteAfectado default "")))
        [errorInfo(422, "VALUE_NOT_ALLOWED", "Valor no permitido.", "El valor recibido no pertenece al catalogo de cliente afectado.", "clienteAfectado")]
    else []
)
++ (
    // tipoMitigante en catalogo
    if (not (catalogoMitigante contains (req.tipoMitigante default "")))
        [errorInfo(422, "VALUE_NOT_ALLOWED", "Valor no permitido.", "El valor recibido no pertenece al catalogo de tipo mitigante.", "tipoMitigante")]
    else []
)
++ (
    // fechaOcurrenciaFin >= fechaOcurrenciaIni (I-07 5.2 INVALID_DATE_RANGE)
    // toJiraDateTime devuelve String con formato yyyy-MM-dd'T'HH:mm:ss.SSSZ (offset sin dos puntos):
    // la coerción a DateTime requiere indicar ese formato explicitamente.
    if (fechaIni != null and fechaFin != null and (toJiraDateTime(fechaFin) as DateTime {format: "yyyy-MM-dd'T'HH:mm:ss.SSSZ"}) < (toJiraDateTime(fechaIni) as DateTime {format: "yyyy-MM-dd'T'HH:mm:ss.SSSZ"}))
        [errorInfo(422, "INVALID_DATE_RANGE", "Rango de fechas invalido.", "La fecha final debe ser igual o posterior a la inicial.", "fechaOcurrenciaFin")]
    else []
)
