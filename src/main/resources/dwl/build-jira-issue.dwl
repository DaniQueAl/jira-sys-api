%dw 2.0
/**
 * Arma el payload nativo de Jira (POST /rest/api/3/issue) desde el request
 * ya validado de la capa de proceso, I-07 4.3.2:
 * - descripcion/impactos/descripcionMitigante -> ADF
 * - servicioAfectado -> customfield_11556 (path/value/niveles)
 * - clienteAfectado/tipoMitigante -> {"id": "<id de la opcion>"} desde catalogo en properties
 * - fechas -> yyyy-MM-dd'T'HH:mm:ss.SSSZ con zona America/Santiago
 */
import * from dwl::Common
output application/json skipNullOn="everywhere"
var req = vars.incidenteRequest

fun parseCatalogo(propKey: String): Object = do {
    var raw = propKey default ""
    ---
    if (isEmpty(raw))
        {}
    else
        (raw splitBy ",") reduce ((item, acc = {}) -> do {
            var partes = item splitBy ":"
            var clave = lower(trim(partes[0] default ""))
            var id = trim(partes[1] default "")
            ---
            acc ++ { (clave): id }
        })
}

//var catalogoCliente = (p('jira.catalogo.clienteAfectado') default "") splitBy "," map trim($)
//var catalogoMitigante = (p('jira.catalogo.tipoMitigante') default "") splitBy "," map trim($)
var catalogoCliente = parseCatalogo(p('jira.catalogo.clienteAfectado'))
var catalogoMitigante = parseCatalogo(p('jira.catalogo.tipoMitigante'))

/*fun idDe(catalogo, valor) = do {
    // Dentro de un bloque do{} el $ anonimo no se resuelve: usar lambda con parametro explicito.
    var par = catalogo find ((item) -> (splitBy(item, ":"))[0] == valor)
    ---
    if (isEmpty(par)) null else (splitBy(par[0], ":"))[1]
}*/
fun idDe(catalogo: Object, valor: String | Null): String | Null =
    if (isEmpty(valor)) null
    else (catalogo[lower(trim(valor default ""))] as String) default null

fun opcion(v) = if (isBlank(v as String default null)) null
	else if ((v as String) matches /\d+/) { id: v as String }
	else { value: v as String }

var servicio = buildServicioAfectado(
    req.servicioAfectado.nivel1,
    (req.servicioAfectado default {}).nivel2,
    (req.servicioAfectado default {}).nivel3)
---
{
    fields: {
        project: { key: req.proyectoJira },
        issuetype: { name: req.tipoTicket },
        summary: req.resumen,
        description: toAdf(req.descripcion),
        customfield_11556: servicio,
        customfield_11195: toAdf(req.impactos),
        customfield_11232: { id: idDe(catalogoCliente, req.clienteAfectado) },
        customfield_11234: { id: idDe(catalogoMitigante, req.tipoMitigante) },
        customfield_11235: toAdf((req.descripcionMitigante default "")),
        customfield_11236: toJiraDateTime(req.fechaOcurrenciaIni),
        customfield_11193: toJiraDateTime(req.fechaOcurrenciaFin)
    }
}
