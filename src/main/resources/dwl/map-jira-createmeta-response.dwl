%dw 2.0
/**
 * Mapea la respuesta 200 de Jira (GET /rest/api/3/issue/createmeta) al contrato de la SYS:
 * { meta, data: { proyecto, tipoTicket, totalCampos, campos[] } }.
 * Por campo: obligatoriedad, tipo de dato y valores permitidos (estilo test-api-5).
 * Si no hay formulario para el proyecto/tipo (o la cuenta no puede crear ahi),
 * responde 404 NOT_FOUND del catalogo I-07.
 */
import * from dwl::Common
output application/json skipNullOn="everywhere"
var project = (payload.projects default [])[0]
var it = (project.issuetypes default [])[0]
var fields = it.fields default {}
---
if (it == null)
    {
        meta: buildMeta(vars.rqDateTime, correlationId, p('api.fullVersion')),
        data: {
            proyecto: { key: vars.projectKey, name: null },
            tipoTicket: { id: null, name: vars.issueType },
            totalCampos: 0,
            campos: []
        }
    }
else
    {
        meta: buildMeta(vars.rqDateTime, correlationId, p('api.fullVersion')),
        data: {
            proyecto: { id: project.id, key: project.key, name: project.name },
            tipoTicket: { id: it.id, name: it.name },
            totalCampos: sizeOf(keysOf(fields)),
            campos: keysOf(fields) map ((k) -> do {
                var m = fields[k]
                ---
                {
                    id: k as String,
                    nombre: m.name,
                    obligatorio: m.required default false,
                    tipo: m.schema."type",
                    items: m.schema.items,
                    custom: m.schema.custom,
                    valoresPermitidos: (m.allowedValues default []) map ((v) -> {
                        id: v.id,
                        value: v.value default v.name default v.key
                    })
                }
            })
        }
    }
