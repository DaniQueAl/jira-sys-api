%dw 2.0
/**
 * Mapea la respuesta 200 de Jira (POST /rest/api/3/issue/{issueKey}/attachments,
 * devuelve un array con el adjunto creado) al contrato de la SYS:
 * { meta, data: { contentVersionId, fileName, estado: OK, idAdjunto, fechaCarga } }.
 * El 207 Multi-Status ante fallo parcial lo construye la capa de proceso (I-07 4.3.3).
 */
import * from dwl::Common
output application/json skipNullOn="everywhere"
var adjunto = payload[0]
---
{
    meta: buildMeta(vars.rqDateTime, correlationId, p('api.fullVersion')),
    data: {
        contentVersionId: vars.adjuntoRequest.contentVersionId,
        fileName: adjunto.filename,
        estado: "OK",
        idAdjunto: adjunto.id,
        fechaCarga: adjunto.created default (now() as String {format: "yyyy-MM-dd'T'HH:mm:ssXXX"})
    }
}
