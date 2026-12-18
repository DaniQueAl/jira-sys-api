%dw 2.0
import * from dwl::Common
output application/json skipNullOn="everywhere"
var e = vars.errorInfo default errorInfo(500, "INTERNAL_ERROR", "No fue posible procesar la solicitud.", "Intente nuevamente.")
---
{
    meta: buildMeta(vars.rqDateTime, correlationId, p('api.fullVersion')),
    errors: [{
        status: e.status,
        code: e.code,
        title: e.title,
        detalle: e.detalle,
        source: if (e.parameter != null) { parameter: e.parameter } else null,
        // Mensajes de validacion devueltos por Jira (solo en JIRA:BAD_REQUEST)
        jiraMessages: e.jiraMessages default null,
        jiraErrors: e.jiraErrors default null
    }]
}
