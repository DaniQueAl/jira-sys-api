%dw 2.0
/**
 * Mapea la respuesta 201 de Jira (POST /rest/api/3/issue) al contrato de la SYS:
 * { meta, data: { issueKey, issueId, self, enlaceTicket, fechaCreacion } }.
 * enlaceTicket se arma desde el host de Jira configurado (I-07 4.3.3).
 */
import * from dwl::Common
output application/json skipNullOn="everywhere"
var jira = payload
// Enlace navegable: se usa jira.siteUrl (sitio real), no el host del gateway api.atlassian.com
var baseUrl = (p('jira.siteUrl') default ("https://" ++ p('jira.host'))) as String
---
{
    meta: buildMeta(vars.rqDateTime, correlationId, p('api.fullVersion')),
    data: {
        issueKey: jira.key,
        issueId: jira.id,
        self: jira.self,
        enlaceTicket: baseUrl ++ "/browse/" ++ jira.key,
        fechaCreacion: now() as String {format: "yyyy-MM-dd'T'HH:mm:ssXXX"}
    }
}
