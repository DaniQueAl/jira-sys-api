%dw 2.0
/**
 * Mapea la respuesta 200 de Jira (GET /rest/api/3/issue/{issueKey}) al contrato de la SYS:
 * { meta, data: { issueKey, statusId, statusName, statusCategory, resolution,
 *   resolutionDate, updated, assignee, enlaceTicket } }.
 * Respuesta minima estilo test-api-5: statusCategory (new | indeterminate | done)
 * es estable ante cambios de idioma del sitio.
 */
import * from dwl::Common
output application/json skipNullOn="everywhere"
var f = payload.fields default {}
// Enlace navegable: se usa jira.siteUrl (sitio real), no el host del gateway api.atlassian.com
var baseUrl = (p('jira.siteUrl') default ("https://" ++ p('jira.host'))) as String
---
{
    meta: buildMeta(vars.rqDateTime, correlationId, p('api.fullVersion')),
    data: {
        issueKey: payload.key,
        statusId: f.status.id,
        statusName: f.status.name,
        // new | indeterminate | done (estable, no depende del idioma)
        statusCategory: f.status.statusCategory.key,
        resolution: f.resolution.name,
        resolutionDate: f.resolutiondate,
        updated: f.updated,
        assignee: f.assignee.displayName,
        enlaceTicket: baseUrl ++ "/browse/" ++ (payload.key default vars.issueKey)
    }
}
